#!/bin/sh

set -e

# Create Kind cluster with CrossNamespaceVolumeDataSource enabled
kind create cluster --config - <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
featureGates:
  CrossNamespaceVolumeDataSource: true
EOF

# Install external snapshotter
: ${SNAPSHOTTER_COMMIT:="v8.3.0"}
SNAPSHOTTER_DIR="snapshotter-$SNAPSHOTTER_COMMIT"
if [ ! -e "$SNAPSHOTTER_DIR" ]; then
    mkdir "$SNAPSHOTTER_DIR"
    curl -L -s https://github.com/kubernetes-csi/external-snapshotter/tarball/"$SNAPSHOTTER_COMMIT" | tar -x -C "$SNAPSHOTTER_DIR" --strip-components 1
fi
kubectl apply -k "$SNAPSHOTTER_DIR"/client/config/crd
kubectl apply -k "$SNAPSHOTTER_DIR"/deploy/kubernetes/snapshot-controller

# Install CSI hostpath driver
: ${CSIDRIVER_COMMIT:="v1.17.0"}
CSIDRIVER_DIR="csidriver-$CSIDRIVER_COMMIT"
if [ ! -e "$CSIDRIVER_DIR" ]; then
    mkdir "$CSIDRIVER_DIR"
    curl -L -s https://github.com/kubernetes-csi/csi-driver-host-path/tarball/"$CSIDRIVER_COMMIT" | tar -x -C "$CSIDRIVER_DIR" --strip-components 1
fi
"$CSIDRIVER_DIR"/deploy/kubernetes-latest/deploy.sh
kubectl apply -f "$CSIDRIVER_DIR"/examples/csi-storageclass.yaml

# Install API Gateway CRDs, which includes ReferenceGrant CRD needed to allow cross-namespace data sources
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/latest/download/standard-install.yaml

# Patch external-provisioner ClusterRole to add ReferenceGrant access
kubectl patch clusterrole external-provisioner-runner --type json --patch-file=/dev/stdin <<EOF
[{
  "op": "add",
  "path": "/rules/-",
  "value": {
    "apiGroups": ["gateway.networking.k8s.io"],
    "resources": ["referencegrants"],
    "verbs": ["get", "list", "watch"]
  }
}]
EOF

# Update feature gates for CSI provisioner
kubectl get statefulsets.apps csi-hostpathplugin -o yaml \
    | sed 's/\(--feature-gates=\)/\1CrossNamespaceVolumeDataSource=true,/' \
    | kubectl apply -f -

# Set CSI hostpath as default storage class
kubectl get storageclasses.storage.k8s.io -o name \
    | xargs -r kubectl patch -p '{"metadata": {"annotations": {"storageclass.kubernetes.io/is-default-class": "false"}}}'
kubectl patch storageclass csi-hostpath-sc -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'

# Set CSI hostpath as default snapshot class
kubectl get volumesnapshotclasses.snapshot.storage.k8s.io -o name \
    | xargs -r kubectl patch --type='merge' -p '{"metadata": {"annotations": {"snapshot.storage.kubernetes.io/is-default-class": "false"}}}'
kubectl patch volumesnapshotclass csi-hostpath-snapclass --type='merge' -p '{"metadata":{"annotations":{"snapshot.storage.kubernetes.io/is-default-class":"true"}}}'