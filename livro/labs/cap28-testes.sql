-- Capítulo 28 — Suíte de testes de RLS
-- Executada por cap28-testes.sh depois de cap28-setup.sql. Cada afirmação
-- falha o script com 'FALHOU' se a regra não se mantiver.

-- ============================================================
-- Suíte de testes (cada afirmação falha o script se não passar)
-- ============================================================
DO $$
BEGIN
  PERFORM cap28_afirma(cap28_conta_visiveis('11111111-1111-1111-1111-111111111111') = 2,
    'tenant 1 vê só os seus pedidos (2)');
  PERFORM cap28_afirma(cap28_conta_visiveis('22222222-2222-2222-2222-222222222222') = 1,
    'tenant 2 vê só os seus pedidos (1)');
  PERFORM cap28_afirma(cap28_conta_visiveis(NULL) = 0,
    'sem contexto de tenant, nenhuma linha é visível (falha segura)');
  PERFORM cap28_afirma(cap28_tenta_inserir('11111111-1111-1111-1111-111111111111',
                                           '11111111-1111-1111-1111-111111111111') = 'permitido',
    'tenant 1 pode inserir para si mesmo');
  PERFORM cap28_afirma(cap28_tenta_inserir('11111111-1111-1111-1111-111111111111',
                                           '22222222-2222-2222-2222-222222222222') = 'bloqueado',
    'tenant 1 NÃO pode inserir para o tenant 2');
END $$;
