## Resumo
Descreva brevemente o que este PR altera (referencie a issue, ex.: `Closes #1`).

## Tipo de mudança
- [ ] `feat:` Nova funcionalidade / coleta / regra
- [ ] `chore:` Manutenção / lint / docs / configuração

## Validação local
- [ ] `ruff check .`
- [ ] `sqlfluff lint sql/admin sql/telemetry`
- [ ] Validação de arquivos YAML em `rules/` e `.github/`
- [ ] `docker run --rm -i hadolint/hadolint < Dockerfile`
- [ ] Confirmado que `.env`, wallets, `tnsnames.ora`, dumps e logs não entram no diff

## Riscos e rollback
Informe impactos no ambiente ou como reverter a mudança.