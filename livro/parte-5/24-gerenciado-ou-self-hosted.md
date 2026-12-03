# Capítulo 24 — Gerenciado ou self-hosted

**Laboratório:** não há laboratório. Use o [inventário de extensões](../labs/cap18-verificar-extensoes.sql) do capítulo 18 no provedor para validar o suporte.

## Problema

O time precisa de um banco em produção. Usar um serviço gerenciado (RDS, Cloud SQL, Azure Database, Supabase e outros) ou operar o próprio PostgreSQL em máquinas ou Kubernetes? A escolha muda o que é responsabilidade sua, o que é configurável e o custo.

## Mecanismo

### O que o provedor assume

Um serviço gerenciado costuma cuidar de:

- instalação, patches de segurança e upgrades de versão menor;
- backup automático e PITR dentro de uma janela de retenção;
- réplicas, failover automático e, em alguns casos, multi-zona;
- monitoramento básico e métricas;
- disco e expansão de storage.

O que continua com você:

- schema, índices, consultas e migrações;
- roles, senhas, rede e acesso;
- escolha de instância e de parâmetros permitidos;
- teste de restauração (o provedor entrega o backup, a validação é sua);
- decisão de extensões e de upgrade de versão maior.

### O que o provedor limita

Parâmetros de servidor são restritos. Extensões são uma lista fechada (capítulo 18). Acesso ao sistema operacional não existe. Algumas funções de administração ficam indisponíveis. Essas limitações afetam arquitetura: uma extensão ou um parâmetro que você planejou pode não existir no provedor.

O guia de decisão trata do tema de forma resumida em [`guia/30-gerenciado.md`](../../guia/30-gerenciado.md). Aqui, a regra é a mesma: valide no provedor antes de decidir.

### Self-hosted

Operar o próprio PostgreSQL dá controle total de versão, parâmetros, extensões e topologia. Custa: automação de backup, failover (Patroni ou similar), monitoramento, patches, certificados, capacidade e on-call. Esse custo costuma ser subestimado, e a conta só fecha com um time dedicado.

### Custo total

Compare o custo total, não a fatura:

- fatura do provedor ou de máquinas e armazenamento;
- horas de engenharia para operar, incluindo incidentes;
- risco de erro operacional em backup e failover;
- custo de migração se for preciso mudar depois.

Um serviço gerenciado com instância cara pode sair mais barato que uma operação própria com time pequeno, e o contrário também acontece.

## Trade-offs

- **Gerenciado**: menos operação, menos controle, dependência de extensões e parâmetros do provedor, saída mais difícil.
- **Self-hosted**: controle total, custo operacional alto, risco de erro humano em operações críticas.
- **Híbrido**: gerenciado para produção e self-hosted para cargas específicas, com dois conjuntos de procedimentos.

## Armadilhas

- Assumir que o recurso existe no provedor sem testar a versão exata.
- Achar que backup do provedor dispensa teste de restauração.
- Migrar para self-hosted para economizar sem contar as horas de operação.
- Não ler a janela de manutenção e o comportamento de failover do provedor.
- Depender de uma extensão só disponível em um provedor, sem plano de saída.

## Critérios de decisão

- Para times pequenos ou sem especialista de banco, gerenciado é a escolha padrão.
- Para exigências de extensão, parâmetro ou topologia que o provedor não atende, avalie self-hosted com o custo total.
- Em qualquer caso, documente: versão, extensões, janela de manutenção, RPO e RTO, e o procedimento de saída.
- Revise a escolha quando a escala, as exigências regulatórias ou o custo mudarem (ADR, capítulo 25).
