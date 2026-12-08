# Quick reference

- The official gnuplot docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# gnuplot | openEuler
Gnuplot is a command-line driven interactive function plotting utility for linux, OSX, MSWin, VMS, and many other platforms. The software is copyrighted but freely distributed (i.e., you don't have to pay for it). It was originally written to allow scientists and students to visualize mathematical functions and data. Gnuplot supports output to many types of terminals, printers, and file formats. It is easily extensible to include new devices.

Gnuplot handles both curves (2 dimensions) and surfaces (3 dimensions). Surfaces can be plotted as a mesh fitting the specified function, floating in the 3-d coordinate space, or as a contour plot on the x-y plane. For 2-d plots, there are also many plot styles including lines, points, boxes, heat maps, stacked histograms, and contoured projections of 3D data. Graphs may be labeled with arbitrary labels and arrows, axis labels, a title, date and time, and a key. The interface includes command-line editing and history on most platforms.

Learn more on [gnuplot homepage](https://gnuplot.sourceforge.net/).

# Supported tags and respective Dockerfile links
The tag of each gnuplot docker image is consist of the version of gnuplot and the version of basic image. The details are as follows
| Tags | Currently | Architectures |
|--|--|--|
|[6.0.6-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/gnuplot/6.0.6/24.03-lts-sp4/Dockerfile) | gnuplot 6.0.6 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/gnuplot` image from docker

	```bash
	docker pull openeuler/gnuplot:{Tag}
	```

- Start an interactive gnuplot container instance

	```bash
	docker run -it --rm openeuler/gnuplot:{Tag}
	```

- Run a gnuplot script on a file in the current directory

	```bash
	docker run --rm -v $PWD:/workspace openeuler/gnuplot:{Tag} gnuplot /workspace/plot.gp
	```

- Start a named container in the background to inspect its logs and shell

	```bash
	docker run -dit --name gnuplot openeuler/gnuplot:{Tag} bash
	```

- View container running logs

	```bash
	docker logs gnuplot
	```

- To get an interactive shell

	```bash
	docker exec -it gnuplot /bin/bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
