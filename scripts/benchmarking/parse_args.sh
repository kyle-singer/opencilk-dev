CREATE_TAR=0
CONFIG_FILE="bench.conf"

while [[ $# -gt 0 ]]; do
  case $1 in
    --config-file)
        shift
        CONFIG_FILE="${1}"
        shift
        ;;
    --tar)
        CREATE_TAR=1
        shift
        ;;
    *)
      echo "Unknown option ${1}"
      exit 1
      ;;
  esac
done
