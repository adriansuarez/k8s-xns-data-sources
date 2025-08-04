# Demo of Cross-namespace Kubernetes Data Sources

This repository contains scripts for configuring a basic Kubernetes with support for Cross-namespace Data Sources, which is an alpha feature introduced in 1.26.

- `setup.sh` create a Kind cluster with the `CrossNamespaceVolumeDataSource` feature gate enabled, using the CSI hostpath driver.
- `create-source.sh` creates the namespace containing the source PVC.
- `create-target.sh` creates the namespace containing the target PVCs, one created with a PVC data source and the other with a VolumeSnapshot data source.
