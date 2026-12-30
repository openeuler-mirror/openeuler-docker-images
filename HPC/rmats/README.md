# Quick reference

- The official rmats docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).
# rmats | openEuler
rMATS turbo is the C/Cython version of rMATS (refer to http://rnaseq-mats.sourceforge.net). The major difference between rMATS turbo and rMATS is speed and space usage. rMATS turbo is 100 times faster and the output file is 1000 times smaller than rMATS. These advantages make analysis and storage of a large scale dataset easy and convenient.


# Supported tags and respective Dockerfile links
The tag of each rmats docker image is consist of the version of rmats and the version of basic image. The details are as follows
| Tags | Currently |  Architectures|
|--|--|--|
|[4.4.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/rmats/4.4.0/24.03-lts-sp4/Dockerfile) | rmats 4.4.0 on openEuler 24.03-lts-sp4 | amd64, arm64 |


# Usage
This image provides rMATS turbo for differential alternative splicing analysis of RNA-Seq data. Mount your data directory and run rMATS as a normal command-line tool.

- Pull the `openeuler/rmats` image from docker

	```bash
	docker pull openeuler/rmats:{Tag}
	```

- Show the rMATS version

	```bash
	docker run --rm openeuler/rmats:{Tag} python /rmats/rmats.py --version
	```

- Starting with BAM files

	Create `.txt` files with a comma separated list of the BAM files per sample group and run rMATS:

	```bash
	docker run -it --rm -v $(pwd):/data -w /data openeuler/rmats:{Tag} python /rmats/rmats.py --b1 /data/b1.txt --b2 /data/b2.txt --gtf /data/the.gtf -t paired --readLength 50 --nthread 4 --od /data/output --tmp /data/tmp_output
	```

- Starting with FASTQ files

	Create `.txt` files with `:` to separate paired reads and `,` to separate replicates per sample group and run rMATS:

	```bash
	docker run -it --rm -v $(pwd):/data -w /data openeuler/rmats:{Tag} python /rmats/rmats.py --s1 /data/s1.txt --s2 /data/s2.txt --gtf /data/the.gtf --bi /data/STAR_binary_index -t paired --readLength 50 --nthread 4 --od /data/output --tmp /data/tmp_output
	```

- Start a container in the background

	```bash
	docker run -dit --name my-rmats openeuler/rmats:{Tag} sleep infinity
	```

- View container running logs

	```bash
	docker logs -f my-rmats
	```

- To get an interactive shell

	```bash
	docker exec -it my-rmats /bin/bash
	```

Learn more on the [Multivariate Analysis of Transcript Splicing (MATS)](https://rnaseq-mats.sourceforge.net).

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
