#!/usr/bin/env bash
# "Envia pro GitHub" num comando só (o mesmo fluxo combinado no Last Night Hotel):
#   1. traz a main mais nova para a branch de trabalho (base)
#   2. commita o que estiver pendente
#   3. dá push na base
#   4. abre um pull request da base para a main (ou reaproveita o que estiver aberto)
#   5. faz o merge na main e deixa a main local atualizada
#
# Uso (na raiz do repositório):
#   tools/enviar_github.sh "mensagem do commit" [arquivo-com-a-descrição-do-PR]
# Sem mensagem, só envia o que já estiver commitado. Precisa do gh logado (gh auth status).
set -euo pipefail

TRABALHO=base
PRINCIPAL=main
MSG="${1:-}"
CORPO="${2:-}"

cd "$(git rev-parse --show-toplevel)"
git fetch origin --quiet

if [ "$(git branch --show-current)" != "$TRABALHO" ]; then
  if git show-ref --verify --quiet "refs/heads/$TRABALHO"; then
    git switch "$TRABALHO"
  else
    git switch -c "$TRABALHO"
  fi
fi

if git show-ref --verify --quiet "refs/remotes/origin/$PRINCIPAL"; then
  git merge --no-edit "origin/$PRINCIPAL" || { echo "Conflito com a $PRINCIPAL: resolva e rode de novo."; exit 1; }
fi

git add -A
if ! git diff --cached --quiet; then
  if [ -z "$MSG" ]; then
    echo "Há mudanças sem mensagem de commit. Uso: tools/enviar_github.sh \"mensagem\""
    exit 1
  fi
  git commit -m "$MSG"
fi

git push -u origin "$TRABALHO"

PR=$(gh pr list --head "$TRABALHO" --base "$PRINCIPAL" --state open --json number -q '.[0].number')
if [ -z "$PR" ]; then
  TITULO=$(git log -1 --pretty=%s)
  if [ -n "$CORPO" ] && [ -f "$CORPO" ]; then
    gh pr create --base "$PRINCIPAL" --head "$TRABALHO" --title "$TITULO" --body-file "$CORPO"
  else
    gh pr create --base "$PRINCIPAL" --head "$TRABALHO" --title "$TITULO" --body "Enviado com tools/enviar_github.sh."
  fi
  PR=$(gh pr list --head "$TRABALHO" --base "$PRINCIPAL" --state open --json number -q '.[0].number')
fi

gh pr merge "$PR" --merge
git fetch origin --quiet
git switch "$PRINCIPAL"
git merge --ff-only "origin/$PRINCIPAL"
git switch "$TRABALHO"
git merge --ff-only "origin/$PRINCIPAL"
echo "Pronto: PR #$PR na $PRINCIPAL."
