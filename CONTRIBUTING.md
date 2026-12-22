# Guia de Contribuição

## 1. Fluxo de trabalho
1. Abra uma issue usando `.github/ISSUE_TEMPLATE/feat.md` ou `.github/ISSUE_TEMPLATE/chore.md`.
2. Crie uma branch a partir da principal (ex.: `feat/coleta-tablespaces` ou `chore/ajustar-sqlfluff`).
3. Faça alterações mantendo o ambiente isolado no `.venv` (Python 3.12) e sem commitar segredos (`.env`, `*.wallet`, `cwallet.sso`, `ewallet.p12`, `tnsnames.ora`, `sqlnet.ora`, `*.dmp`, `*.log`).
4. Abra o Pull Request usando `.github/PULL_REQUEST_TEMPLATE.md` com título no padrão `feat: ...` ou `chore: ...`.

## 2. Verificações locais antes do PR
Com o `.venv` ativo na raiz do repositório:

```bash
ruff check .
sqlfluff lint sql/admin sql/telemetry
python -c "import pathlib, yaml; [yaml.safe_load(p.read_text(encoding='utf-8')) for p in list(pathlib.Path('.github').rglob('*.yml')) + list(pathlib.Path('rules').rglob('*.yml'))]"
docker run --rm -i hadolint/hadolint < Dockerfile