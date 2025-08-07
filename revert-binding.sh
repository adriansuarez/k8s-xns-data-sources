#!/bin/sh

set -e

# Get UID of PVC and associated PV
read uid pv <<EOF
$(kubectl -n source get pvc volume -o jsonpath='{.metadata.uid}{" "}{.spec.volumeName}')
EOF

# Patch PV so that it references PVC
kubectl patch pv "$pv" --type=json --patch-file=/dev/stdin <<EOF
[{
  "op": "add",
  "path": "/spec/claimRef",
  "value": {
    "apiVersion": "v1",
    "kind": "PersistentVolume",
    "namespace": "source",
    "name": "volume",
    "uid": "$uid"
  }
}]
EOF
