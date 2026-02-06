#!/bin/zsh

# map SSH Host -> "User|Email"
# Edit these values to match your git accounts
typeset -A GIT_ACCOUNTS
GIT_ACCOUNTS=(
  "github-personal" "Your Name|personal@email.com"
  "github-work"     "Your Name|work@email.com"
)

# get remote URL
ORIGIN_URL=$(git remote get-url origin 2>/dev/null)
if [[ $? -ne 0 ]]; then
    return 0
fi

# detect SSH host: git@<SSHHOST>:repo
if [[ "$ORIGIN_URL" =~ git@([^:]+): ]]; then
    SSHHOST="${match[1]}"
else
    return 0
fi

# find correct account
if [[ -n "${GIT_ACCOUNTS[$SSHHOST]}" ]]; then
    IFS="|" read GIT_USER GIT_EMAIL <<< "${GIT_ACCOUNTS[$SSHHOST]}"

    git config user.name  "$GIT_USER"
    git config user.email "$GIT_EMAIL"

    echo "Auto Git account: $GIT_USER <$GIT_EMAIL> ($SSHHOST)"
fi

return 0
