# Quick reference

- The official GEOS docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# GEOS | openEuler

Current GEOS docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

GEOS is a C++ library for performing operations on two-dimensional vector geometries. It is primarily a port of the JTS Topology Suite Java library. It provides many of the algorithms used by PostGIS, the Shapely package for Python, the sf package for R, and others.

Learn more on [GEOS](https://libgeos.org/).

# Supported tags and respective Dockerfile links

The tag of each `geos` docker image is consist of the version of `geos` and the version of basic image. The details are as follows

| Tag                                                                                                                              | Currently                               | Architectures |
|----------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------|---------------|
| [3.15.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/geos/3.15.1/24.03-lts-sp4/Dockerfile) | GEOS 3.15.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/geos` image from docker

	```bash
	docker pull openeuler/geos:{Tag}
	```

- Run with an interactive shell

	You can start the container with an interactive shell to compile and run your own code using GEOS.

	```bash
	docker run -it --rm --name my-geos openeuler/geos:{Tag} bash
	```

- Sample code

	geos_hello_world.c

	```c
	#include <stdio.h>
	#include <stdarg.h>
	#include <geos_c.h>

	static void geos_msg_handler(const char* fmt, ...)
	{
	    va_list ap;
	    va_start(ap, fmt);
	    vprintf(fmt, ap);
	    va_end(ap);
	}

	int main()
	{
	    initGEOS(geos_msg_handler, geos_msg_handler);
	    GEOSWKTReader* reader = GEOSWKTReader_create();
	    GEOSGeometry* geom = GEOSWKTReader_read(reader, "POINT(1 1)");
	    GEOSWKTWriter* writer = GEOSWKTWriter_create();
	    char* wkt = GEOSWKTWriter_write(writer, geom);
	    printf("Geometry: %s\n", wkt);
	    GEOSWKTReader_destroy(reader);
	    GEOSWKTWriter_destroy(writer);
	    GEOSGeom_destroy(geom);
	    GEOSFree(wkt);
	    finishGEOS();
	    return 0;
	}
	```

- Compilation instructions

	Compile the program with the compiler and linker flags reported by `geos-config`:

	```bash
	cc geos_hello_world.c -o geos_hello_world $(geos-config --cflags --ldflags) -lgeos_c
	```

- Running the program

	```bash
	./geos_hello_world
	```

	Expected output:

	```
	Geometry: POINT (1 1)
	```

- View the container running logs

	```bash
	docker logs -f my-geos
	```

- To get an interactive shell in the running container

	```bash
	docker exec -it my-geos /bin/bash
	```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
