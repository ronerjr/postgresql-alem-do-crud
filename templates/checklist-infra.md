# Checklist de Infraestrutura de Banco de Dados (PostgreSQL)

## Disponibilidade
- [ ] Réplicas e failover testados
- [ ] Backups automatizados com restore validado
- [ ] RPO/RTO definidos

## Performance e observabilidade
- [ ] Queries lentas monitoradas
- [ ] Índices revisados
- [ ] Connection pooling configurado
- [ ] Alertas de recursos e conexões ativos
- [ ] Autovacuum ajustado

## Segurança
- [ ] Acessos documentados e revisados
- [ ] Segredos em secret manager
- [ ] Auditoria de acessos sensíveis habilitada
- [ ] Dados sensíveis com política de retenção
