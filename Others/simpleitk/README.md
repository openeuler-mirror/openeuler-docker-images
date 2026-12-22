# Quick reference

- The official SimpleITK docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# SimpleITK | openEuler
Current SimpleITK docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

SimpleITK is an image analysis toolkit with a large number of components supporting general filtering operations, image segmentation and registration. It is built on top of the Insight Segmentation and Registration Toolkit [ITK](https://www.itk.org) with the intent of providing a simplified interface to ITK. SimpleITK itself is written in C++ but is available for a large number of programming languages. Currently, these include:

* [Python](http://www.python.org)
* [R](https://www.r-project.org)
* [Java](http://www.java.com)
* [C#](http://msdn.microsoft.com/en-us/vcsharp/default.aspx)
* [Lua](http://www.lua.org)
* [TCL](https://www.tcl.tk/)
* [Ruby](https://www.ruby-lang.org/en/)

SimpleITK is licensed under the [Apache License](http://www.opensource.org/licenses/apache2.0.php).

Learn more on [SimpleITK - Home](https://simpleitk.org/).

# Supported tags and respective Dockerfile links
The tag of each `simpleitk` docker image is consist of the version of `simpleitk` and the version of basic image. The details are as follows
|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[2.6.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/simpleitk/2.6.0/24.03-lts-sp4/Dockerfile) | SimpleITK 2.6.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/simpleitk` image from docker

	```bash
	docker pull openeuler/simpleitk:{Tag}
	```

- Check the installed SimpleITK version

	```bash
	docker run --rm openeuler/simpleitk:{Tag} python3 -c "import SimpleITK as sitk; print(sitk.Version_VersionString())"
	```

- Create, smooth, write and read back an image from the current directory

	```bash
	docker run --rm -v "$(pwd)":/workspace -w /workspace openeuler/simpleitk:{Tag} python3 -c '
	import SimpleITK as sitk
	image = sitk.Image(16, 16, sitk.sitkFloat32)
	image.SetPixel(8, 8, 1.0)
	smoothed = sitk.SmoothingRecursiveGaussian(image, 1.0)
	sitk.WriteImage(smoothed, "smoothed.nrrd")
	read_back = sitk.ReadImage("smoothed.nrrd")
	print(read_back.GetSize())
	'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-simpleitk openeuler/simpleitk:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-simpleitk
	```

- Open an interactive shell inside a running container

	```bash
	docker exec -it my-simpleitk bash
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
