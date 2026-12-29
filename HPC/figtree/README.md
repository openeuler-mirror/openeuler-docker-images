# Quick reference

- The official FigTree docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# FigTree | openEuler
FigTree is designed as a graphical viewer of phylogenetic trees and as a program for producing publication-ready figures. As with most of my programs, it was written for my own needs so may not be as polished and feature-complete as a commercial program. In particular it is designed to display summarized and annotated trees produced by BEAST.

The FigTree distribution is installed under `/opt/figtree`, and the `figtree` command is available on `PATH`.

Learn more on [FigTree](http://tree.bio.ed.ac.uk/software/figtree/).

# Supported tags and respective Dockerfile links
The tag of each FigTree docker image is consist of the version of FigTree and the version of basic image. The details are as follows:
| Tags | Currently | Architectures |
|--|--|--|
|[1.4.4-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/HPC/figtree/1.4.4/24.03-lts-sp4/Dockerfile) | FigTree 1.4.4 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
- Ensure that you have Docker installed, or are using Docker for Linux containers if on Windows.
- Obtain the FigTree docker image from DockerHub:
	```docker pull openeuler/figtree:{Tag}```
- Run the Docker container to launch an interactive FigTree environment:
	```docker run -it --name my-figtree openeuler/figtree:{Tag}```
- Export a tree to a PNG image using the command-line mode:
	```docker run --rm -v "$(pwd)":/workspace openeuler/figtree:{Tag} figtree -graphic PNG -width 800 -height 600 /opt/figtree/influenza.tree /workspace/out.png```
- View the logs of a running container:
	```docker logs my-figtree```
- Open an interactive shell inside a running container:
	```docker exec -it my-figtree bash```
- Verify the installation inside the container:
	```figtree -help```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
