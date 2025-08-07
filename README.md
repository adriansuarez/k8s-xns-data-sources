# Demo of cross-namespace data migration in Kubernetes

This repository contains scripts for configuring a basic Kubernetes with support for Cross-namespace Data Sources, which is an alpha feature introduced in 1.26, and for rebinding PVCs and PVs to enable movement of data from one namespace to another.

- `setup.sh` create a Kind cluster with the `CrossNamespaceVolumeDataSource` feature gate enabled, using the CSI hostpath driver.
- `create-source.sh` creates the namespace containing the source PVC.
- `create-target.sh` creates the namespace containing the target PVCs, one created with a PVC data source and the other with a VolumeSnapshot data source.
- `rebind-target.sh` creates the namespace containing the target PVC, which is bound to the PV dynamically provisioned by the source PVC.
