# Checklist de Migração de Schema/Dados em Produção

## Antes
- [ ] Migração backward-compatible
- [ ] Teste em staging com volume representativo
- [ ] Tempo de execução medido
- [ ] Locks identificados e minimizados
- [ ] Rollback definido e testado
- [ ] Alertas e dashboards configurados
- [ ] Times dependentes comunicados

## Durante
- [ ] Locks, replicação, CPU e I/O monitorados
- [ ] Critério de abort documentado
- [ ] Rollback disponível

## Depois
- [ ] Dados validados
- [ ] Queries críticas comparadas antes/depois
- [ ] Réplicas saudáveis
- [ ] Documentação atualizada
