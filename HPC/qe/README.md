# Quick reference

- The official Quantum ESPRESSO docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# qe | openEuler
This is the distribution of the Quantum ESPRESSO suite of codes (ESPRESSO: opEn-Source Package for Research in Electronic Structure, Simulation, and Optimization).

Learn more on [Quantum Espresso - Advancing quantum simulations of materials for everyone](https://www.quantum-espresso.org/).

# Supported tags and respective Dockerfile links
The tag of each `qe` docker image is consist of the version of `qe` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
| [7.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/qe/7.6/24.03-lts-sp4/Dockerfile) | Quantum ESPRESSO 7.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` and `container startup options` based on their requirements.

- Pull the `openeuler/qe` image from docker

	```bash
	docker pull openeuler/qe:{Tag}
	```

- Start a container

	```bash
	docker run -it --rm openeuler/qe:{Tag}
	```

- Run a Quantum ESPRESSO calculation

	Quantum ESPRESSO reads its input from an input file and uses pseudopotentials from the directory specified by `pseudo_dir` or the `ESPRESSO_PSEUDO` environment variable. Mount the working directory containing the input file and pseudopotentials, then run the calculation:

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/qe:{Tag} pw.x -in pw.scf.in
	```

- Run in parallel with MPI

	```bash
	docker run --rm -v $PWD:/workspace -w /workspace openeuler/qe:{Tag} mpirun -np 4 pw.x -in pw.scf.in
	```

	Where `4` is the number of MPI processes to be used.

- View the logs of a running container

	```bash
	docker logs <container>
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it <container> bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
