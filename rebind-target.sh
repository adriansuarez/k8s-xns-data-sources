#!/bin/sh

set -e

kubectl get namespaces target 2>/dev/null || kubectl create namespace target

# Get PV bound to source PVC and set claim ref to target PVC
pv="$(kubectl -n source get pvc volume -o jsonpath="{.spec.volumeName}")"
kubectl patch pv "$pv" --type=json --patch-file=/dev/stdin <<EOF
[{
  "op": "add",
  "path": "/spec/claimRef",
  "value": {
    "apiVersion": "v1",
    "kind": "PersistentVolume",
    "namespace": "target",
    "name": "volume"
  }
}]
EOF

# Create the target PVC and a pod that reads the contents of the volume
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: volume
  namespace: target
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  volumeName: "$pv"
  storageClassName: csi-hostpath-sc
  volumeMode: Filesystem
---
apiVersion: v1
kind: Pod
metadata:
  name: list-volume
  namespace: target
spec:
  restartPolicy: Never
  volumes:
  - name: volume
    persistentVolumeClaim:
      claimName: volume
  containers:
  - name: main
    image: busybox
    args:
    - tree
    - /volume
    volumeMounts:
    - mountPath: /volume
      name: volume
EOF
