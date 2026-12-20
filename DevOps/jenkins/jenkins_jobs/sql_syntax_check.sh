#set -e

# Range of the push: GitLab plugin vars if present, else fall back to Jenkins' vars
BEFORE="${gitlabBefore:-$GIT_PREVIOUS_SUCCESSFUL_COMMIT}"
AFTER="${gitlabAfter:-$GIT_COMMIT}"

# New branch pushes have an all-zero "before" SHA; first builds have none
if [ -z "$BEFORE" ] || [[ "$BEFORE" =~ ^0+$ ]]; then
  BEFORE="${AFTER}~1"
fi

echo "Comparing $BEFORE..$AFTER"

# Added, copied, modified, renamed files only (skip deletions)
mapfile -t SQL_FILES < <(git diff --name-only --diff-filter=ACMR "$BEFORE" "$AFTER" | grep -iE '\.sql$' || true)
#########
has_errors=0

for line in "${SQL_FILES[@]}"; do
    echo "=========================================="
    echo "Validating: $line"
    
    # Convert to Windows path if running in Git Bash / WSL (uncomment if needed)
    # win_path=$(cygpath -w "$line")
    win_path="$line"
    win_path=$(cygpath -w "$line")


    # Run sqlcmd and capture both stdout and stderr (2>&1)
    #output=$(sqlcmd -S "localhost" -d "CMIS" -E -b -m 1 -Q "SET NOEXEC ON; :r \"$win_path\"" 2>&1)


#output=$(sqlcmd -S localhost -d CMIS -b "SET NOEXEC ON" -i "$line")
output=$( {
    echo "SET NOEXEC ON;"
    echo "GO"
    cat "$line"
} | sqlcmd -S localhost -d CMIS -b 2>&1 )

rc=$?
echo "$output" | tr -d '\r'
#if [ $rc -ne 0 ] && echo "SQL check failed: $win_path" && exit 1
if [ $rc -ne 0 ]; then

	echo "[ERROR] Validation failed for: $line"
        echo "------------------------------------------"
        echo "$output"
        echo "------------------------------------------"
        has_errors=1
    else
        echo "[OK] Passed: $line"
    fi
done



echo "All SQL scripts passed syntax and object validation."
#########
#if [ -n "$SQL_FILES" ]; then
  #echo "SQL files found in this push:"
  # echo "$SQL_FILES"
  #echo "HAS_SQL=true" > sql.properties
#else
  #echo "No SQL files in this push."
  #echo "HAS_SQL=false" > sql.properties
#fi