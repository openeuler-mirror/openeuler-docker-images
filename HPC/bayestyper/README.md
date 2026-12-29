# Quick reference
- The official BayesTyper docker image.
- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).
- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# BayesTyper | openEuler
BayesTyper performs genotyping of all types of variation (including SNPs, indels and complex structural variants) based on an input set of variants and read k-mer counts. Internally, BayesTyper uses exact alignment of k-mers to a graph representation of the input variants and reference sequence in combination with a probabilistic model of k-mer counts to do genotyping.
Learn more at [BayesTyper](https://github.com/bioinformatics-centre/BayesTyper).

# Supported tags and respective Dockerfile links
The tag of each bayestyper docker image is consist of the version of bayestyper and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|------|-----------|---------------|
|[1.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/bayestyper/1.5/24.03-lts-sp4/Dockerfile) | BayesTyper 1.5 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the bayestyper docker image from DockerHub:
	```
	docker pull openeuler/bayestyper:{Tag}
	```
- Run the Docker container to launch the BayesTyper environment:
	```
	docker run -it --name my-bayestyper openeuler/bayestyper:{Tag}
	```
- View the logs of the container:
	```
	docker logs -f my-bayestyper
	```
- Open an interactive shell in the container:
	```
	docker exec -it my-bayestyper bash
	```
- Verify the installation inside the container:
	```
	bayesTyper
	bayesTyperTools
	```
- Genotype variants with BayesTyper:
	```
	bayesTyper cluster -v <candidate_variants_prefix>.vcf.gz -s <samples>.tsv -g <ref_build>_canon.fa -d <ref_build>_decoy.fa -p <num_threads>
	bayesTyper genotype -v bayestyper_unit_<unit_id>/variant_clusters.bin -c bayestyper_cluster_data -s <samples>.tsv -g <ref_build>_canon.fa -d <ref_build>_decoy.fa -o bayestyper_unit_<unit_id>/bayestyper -z -p <num_threads>
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
