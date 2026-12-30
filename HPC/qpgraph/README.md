# Quick reference

- The official qpgraph docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# qpgraph | openEuler
Estimate gene and eQTL networks from high-throughput expression and genotyping assays. The implemented methodology is based on undirected Gaussian graphical models, and more concretely, in q-order partial correlation graphs, or qp-graphs for short. The qp-graph methodology provides a robust way to estimate direct associations from multivariate data where the number of random variables p (in this case the number of genes in the rows) is much larger than the number of multivariate observations n (in this case the number of samples in the columns, i.e., where p >> n.

Learn more on [Bioconductor - qpgraph](https://bioconductor.org/packages/release/bioc/html/qpgraph.html).

# Supported tags and respective Dockerfile links
The tag of each qpgraph docker image is consist of the version of qpgraph and the version of basic image. The details are as follows:

| Tags | Currently |  Architectures|
|--|--|--|
|[2.48.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/qpgraph/2.48.0/24.03-lts-sp4/Dockerfile) | qpgraph 2.48.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the qpgraph docker image from DockerHub:
	```docker pull openeuler/qpgraph:{Tag}```
- Run the Docker container to launch the qpgraph R environment.
	```docker run -it openeuler/qpgraph:{Tag}```
- View the logs of a running container:
	```docker logs <container>```
- Open an interactive shell inside a running container:
	```docker exec -it <container> bash```
- Verify the installation inside the container:
	```R -e "library(qpgraph); packageVersion('qpgraph')"```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
