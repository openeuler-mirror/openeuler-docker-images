# Quick reference

- The official Open Babel docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# openbabel | openEuler
Open Babel is a chemical toolbox designed to speak the many languages of chemical data. It's an open, collaborative project allowing anyone to search, convert, analyze, or store data from molecular modeling, chemistry, solid-state materials, biochemistry, or related areas.

* Ready-to-use programs, and complete programmer's toolkit
* Read, write and convert over 90 chemical file formats
* Filter and search molecular files using SMARTS and other methods
* Generate 2D and 3D coordinates for SMILES, InChI and other formats
* Supports molecular modeling, cheminformatics, bioinformatics, organic chemistry, inorganic chemistry, solid-state materials, nuclear chemistry...

Open Babel is distributed under the GNU General Public License (GPL). This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation version 2 of the License.

Learn more on [Open Babel - the chemistry toolbox — Open Babel openbabel-3-2-0 documentation](https://openbabel.org/).

# Supported tags and respective Dockerfile links
The tag of each `openbabel` docker image is consist of the version of `openbabel` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[3.2.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/openbabel/3.2.1/24.03-lts-sp4/Dockerfile)| Open Babel 3.2.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/openbabel` image from docker

	```bash
	docker pull openeuler/openbabel:{Tag}
	```

- Start an interactive container

	```bash
	docker run -it --name my-openbabel openeuler/openbabel:{Tag}
	```

- Verify the installation inside the container

	```bash
	docker run --rm openeuler/openbabel:{Tag} obabel -V
	```

- Convert a SMILES string with the `obabel` command

	```bash
	docker run --rm openeuler/openbabel:{Tag} obabel -:"CCO" -osmi
	```

- View the logs of a running container

	```bash
	docker logs my-openbabel
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-openbabel bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
