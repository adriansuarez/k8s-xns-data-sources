#!/bin/sh

set -e

kubectl get namespaces target 2>/dev/null || kubectl create namespace target

# Create a PVC with a PVC data source from the source namespace, and a pod that
# lists the content of the volume.
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-from-pvc
  namespace: target
spec:
  dataSourceRef:
    name: volume
    namespace: source
    kind: PersistentVolumeClaim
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
  name: list-pvc-from-pvc
  namespace: target
spec:
  restartPolicy: Never
  volumes:
  - name: volume
    persistentVolumeClaim:
      claimName: pvc-from-pvc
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

# Create a snapshot of the PVC in the source namespace, a PVC with that
# snapshot as the data source, and a pod that lists the content of the volume.
kubectl apply -f - <<EOF
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshot
metadata:
  name: snapshot
  namespace: source
spec:
  volumeSnapshotClassName: csi-hostpath-snapclass
  source:
    persistentVolumeClaimName: volume
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-from-vs
  namespace: target
spec:
  dataSourceRef:
    name: snapshot
    namespace: source
    kind: VolumeSnapshot
    apiGroup: snapshot.storage.k8s.io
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
  name: list-pvc-from-vs
  namespace: target
spec:
  restartPolicy: Never
  volumes:
  - name: volume
    persistentVolumeClaim:
      claimName: pvc-from-vs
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
