# Quick reference

- The official manta docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# manta | openEuler

Manta calls structural variants (SVs) and indels from mapped paired-end sequencing reads. It is optimized for analysis of germline variation in small sets of individuals and somatic variation in tumor/normal sample pairs. Manta discovers, assembles and scores large-scale SVs, medium-sized indels and large insertions within a single efficient workflow. The method is designed for rapid analysis on standard compute hardware: NA12878 at 50x genomic coverage is analyzed in less than 20 minutes on a 20 core server, and most WGS tumor/normal analyses can be completed within 2 hours. Manta combines paired and split-read evidence during SV discovery and scoring to improve accuracy, but does not require split-reads or successful breakpoint assemblies to report a variant in cases where there is strong evidence otherwise. It provides scoring models for germline variants in small sets of diploid samples and somatic variants in matched tumor/normal sample pairs. There is experimental support for analysis of unmatched tumor samples as well. Manta accepts input read mappings from BAM or CRAM files and reports all SV and indel inferences in VCF 4.1 format.

Learn more on [GitHub - Illumina/manta: Structural variant and indel caller for mapped sequencing data · GitHub](https://github.com/Illumina/manta).

# Supported tags and respective Dockerfile links

The tag of each `manta` docker image is consist of the version of `manta` and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|------|-----------|---------------|
| [1.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/manta/1.6.0/24.03-lts-sp4/Dockerfile) | Manta 1.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

Here, users can select the corresponding `{Tag}` by requirements.

- Pull the `openeuler/manta` image from docker

	```bash
	docker pull openeuler/manta:{Tag}
	```

- Start an interactive manta container

	```bash
	docker run -it --name my-manta openeuler/manta:{Tag}
	```

- Run the Manta workflow demo included with the installation

	```bash
	docker run --rm -v /path/to/data:/data openeuler/manta:{Tag} bash -c "cd /data && python /opt/manta/bin/runMantaWorkflowDemo.py"
	```

- Configure and run a Manta analysis

	```bash
	configManta.py \
	--normalBam HCC1187BL.cram \
	--tumorBam HCC1187C.cram \
	--referenceFasta hg19.fa \
	--runDir MantaWorkflow
	MantaWorkflow/runWorkflow.py -j 8
	```

- Check the logs of the running container

	```bash
	docker logs -f my-manta
	```

- Execute a Manta command in the running container

	```bash
	docker exec -it my-manta configManta.py --version
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
