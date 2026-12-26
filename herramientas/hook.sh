#!/bin/sh
# Ejecuta coord.py con el Python disponible. En Windows, python3 puede faltar o
# ser un acceso a la tienda que no funciona, por eso se prueba cada uno.
dir=$(dirname "$0")
for p in python3 python py; do
  if "$p" -c "import sys; sys.exit(sys.version_info < (3, 9))" >/dev/null 2>&1; then
    exec "$p" "$dir/coord.py" "$@"
  fi
done
echo "coord.py: no encontré Python 3.9 o superior; la sincronía no funciona." >&2
[ "$1" = proteger ] && exit 2   # sin poder comprobar, frena la edición
exit 0
