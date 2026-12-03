-- Capítulo 21 — Migrações sem downtime: expand-contract
-- Uma sessão. Requer o contêiner de livro/labs.
--   docker compose exec postgres psql -U postgres -d lab

\timing on

-- ============================================================
-- Cenário: a coluna clientes.nome_completo precisa virar duas colunas
-- (primeiro_nome, sobrenome). Não podemos parar o serviço.
-- ============================================================
DROP TABLE IF EXISTS cap21_clientes;
CREATE TABLE cap21_clientes (id bigint PRIMARY KEY, nome_completo text NOT NULL);
INSERT INTO cap21_clientes SELECT g, 'Cliente Numero ' || g FROM generate_series(1, 200000) g;

-- ============================================================
-- Fase 1 — EXPAND: adicionar sem reescrever a tabela
-- ============================================================
-- Coluna nova sem DEFAULT volátil é metadado apenas (sem reescrita).
-- lock_timeout evita enfileirar leituras atrás de um lock ACCESS EXCLUSIVE.
SET lock_timeout = '3s';
ALTER TABLE cap21_clientes ADD COLUMN primeiro_nome text;
ALTER TABLE cap21_clientes ADD COLUMN sobrenome text;
RESET lock_timeout;

-- A coluna nova existe e é NULL para todas as linhas antigas.
SELECT count(*) FILTER (WHERE primeiro_nome IS NULL) AS sem_preencher FROM cap21_clientes;

-- ============================================================
-- Fase 2 — COMPATIBILIZAR: a aplicação escreve nos dois formatos
-- ============================================================
-- Trigger garante que toda escrita nova preencha as duas formas.
-- (Na prática, a aplicação pode fazer isso; o trigger cobre o período de transição.)
CREATE OR REPLACE FUNCTION cap21_sincroniza() RETURNS trigger AS $$
BEGIN
  IF NEW.nome_completo IS NOT NULL AND (NEW.primeiro_nome IS NULL OR NEW.sobrenome IS NULL) THEN
    NEW.primeiro_nome := split_part(NEW.nome_completo, ' ', 1);
    NEW.sobrenome     := NULLIF(substring(NEW.nome_completo from position(' ' in NEW.nome_completo) + 1), NEW.nome_completo);
  END IF;
  RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER cap21_sincroniza_trg BEFORE INSERT OR UPDATE ON cap21_clientes
FOR EACH ROW EXECUTE FUNCTION cap21_sincroniza();

-- Escrita nova já sai nos dois formatos:
INSERT INTO cap21_clientes VALUES (999999, 'Ana Souza Lima');
SELECT primeiro_nome, sobrenome FROM cap21_clientes WHERE id = 999999;

-- ============================================================
-- Fase 3 — BACKFILL em lotes (não um UPDATE massivo)
-- ============================================================
-- Lotes de 10 mil, com pausa entre eles para não saturar I/O e para liberar locks.
DO $$
DECLARE
  lote_ini bigint := 0;
  lote_fim bigint;
  total int := 0;
  linhas int;
BEGIN
  LOOP
    lote_fim := lote_ini + 10000;
    UPDATE cap21_clientes
       SET primeiro_nome = split_part(nome_completo, ' ', 1),
           sobrenome     = NULLIF(substring(nome_completo from position(' ' in nome_completo) + 1), nome_completo)
     WHERE id > lote_ini AND id <= lote_fim AND primeiro_nome IS NULL;
    GET DIAGNOSTICS linhas = ROW_COUNT;
    total := total + linhas;
    EXIT WHEN lote_fim >= (SELECT max(id) FROM cap21_clientes);
    lote_ini := lote_fim;
    COMMIT;   -- permitido em DO quando o DO não está dentro de BEGIN explícito (PG11+)
  END LOOP;
  RAISE NOTICE 'linhas preenchidas: %', total;
END $$;
-- NOTA: o COMMIT por lote só funciona se o DO não estiver dentro de BEGIN.
-- Em produção, prefira um worker/script que commita por lote, com pausa e métrica.

SELECT count(*) FILTER (WHERE primeiro_nome IS NULL) AS sem_preencher FROM cap21_clientes;
-- Esperado: 0 (ou só as linhas inseridas durante o backfill, que o trigger já preencheu).

-- ============================================================
-- Fase 4 — MIGRAR LEITURA e VALIDAR
-- ============================================================
-- Compare os dois formatos antes de desligar o antigo:
SELECT count(*) AS divergentes FROM cap21_clientes
WHERE nome_completo <> trim(primeiro_nome || COALESCE(' ' || sobrenome, ''));
-- Esperado: 0.

-- ============================================================
-- Fase 5 — CONTRAIR: remover o formato antigo só depois da transição
-- ============================================================
-- Aqui NÃO executamos (era o ponto de não retorno). Quando tudo estiver validado:
--   DROP TRIGGER cap21_sincroniza_trg ON cap21_clientes;
--   ALTER TABLE cap21_clientes DROP COLUMN nome_completo;
-- Antes disso, confirme em monitoramento que nenhuma consulta lê nome_completo.

-- Resultado esperado (resumo):
--  * Fase 1: ADD COLUMN sem reescrita.
--  * Fase 2: trigger preenche as duas formas em escritas novas.
--  * Fase 3: backfill em lotes.
--  * Fase 4: divergentes = 0.
--  * Fase 5: não executada, por segurança.
