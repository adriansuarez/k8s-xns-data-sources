#!/bin/sh

set -e

kubectl create namespace source

# Create source PVC, a pod that populates it with empty files, and a
# ReferenceGrant that allows the target namespace to use its PVCs and
# VolumeSnapshots as data sources.
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: volume
  namespace: source
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  storageClassName: csi-hostpath-sc
  volumeMode: Filesystem
---
apiVersion: v1
kind: Pod
metadata:
  name: volume-populator
  namespace: source
spec:
  volumes:
  - name: volume
    persistentVolumeClaim:
      claimName: volume
  containers:
  - name: main
    image: busybox
    args:
    - sh
    - -c
    - 'cd /volume && ( date +%Y%m%dT%H%M%S | xargs touch ) && ls -l'
    volumeMounts:
    - mountPath: /volume
      name: volume
---
apiVersion: gateway.networking.k8s.io/v1beta1
kind: ReferenceGrant
metadata:
  name: allow-target
  namespace: source
spec:
  from:
  - group: ""
    kind: PersistentVolumeClaim
    namespace: target
  to:
  - group: snapshot.storage.k8s.io
    kind: VolumeSnapshot
  - group: ""
    kind: PersistentVolumeClaim
EOF
