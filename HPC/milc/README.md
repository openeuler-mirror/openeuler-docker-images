# Quick reference

- The official MILC docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative), [openEuler](https://gitee.com/openeuler/community).

# MILC | openEuler
Current MILC docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The MILC Code is a body of high performance research software written in C (with some C++) for doing SU(3) lattice gauge theory on high performance computers as well as single-processor workstations. A wide variety of applications are included, such as the RHMC algorithm for HISQ fermions (su3_rhmd_hisq).

Learn more on [MILC QCD](https://github.com/milc-qcd/milc_qcd).

# Supported tags and respective Dockerfile links
The tag of each `milc` docker image is consist of the version of `milc` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[551dc47-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/551dc47/24.03-lts-sp4/Dockerfile) | milc 551dc47 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[5ba70ca-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/5ba70ca/24.03-lts-sp4/Dockerfile) | milc 5ba70ca on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[6b9b8a0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/6b9b8a0/24.03-lts-sp4/Dockerfile) | milc 6b9b8a0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[develop-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/develop/24.03-lts-sp4/Dockerfile) | milc develop on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/1.0.0/24.03-lts-sp4/Dockerfile) | MILC 1.0.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[786ba79-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/786ba79/24.03-lts-sp4/Dockerfile) | MILC 786ba79 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[6bd16fc-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/6bd16fc/24.03-lts-sp4/Dockerfile) | MILC 6bd16fc on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[1.0.0-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/milc/1.0.0/24.03-lts-sp3/Dockerfile) | MILC 1.0.0 on openEuler 24.03-LTS-SP3 | amd64, arm64 |

# Usage
Here, users can select the corresponding `{Tag}` by their requirements.

- Pull the `openeuler/milc` image from docker

	```
	docker pull openeuler/milc:{Tag}
	```

- Start a `milc` instance

	```
	docker run -it --rm openeuler/milc:{Tag}
	```

- Run MILC program (example with su3_rhmd_hisq using 4 MPI processes)

	```bash
	cd /opt/milc_qcd/build/ks_imp_rhmc
	mpirun --allow-run-as-root -np 4 ./su3_rhmd_hisq
	```

	Note: MILC programs require input parameter files. Users need to prepare appropriate input files for their specific physics problems.

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).