# Quick reference

- The official Spring Framework docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitee.com/openeuler/cloudnative), [openEuler](https://gitee.com/openeuler/community).

# Spring Framework | openEuler
Current Spring Framework docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

The Spring Framework provides a comprehensive programming and configuration model for modern Java-based enterprise applications - on any kind of deployment platform.

A key element of Spring is infrastructural support at the application level: Spring focuses on the "plumbing" of enterprise applications so that teams can focus on application-level business logic, without unnecessary ties to specific deployment environments.

Learn more about Spring Framework on [Spring Framework Website](https://spring.io/projects/spring-framework)⁠.

# Supported tags and respective Dockerfile links
The tag of each `spring-framework` docker image is consist of the version of `spring-framework` and the version of basic image. The details are as follows

| Tag                                                                                                                                         | Currently                                          | Architectures |
|---------------------------------------------------------------------------------------------------------------------------------------------|----------------------------------------------------|---------------|
|[7.1.0-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.1.0/24.03-lts-sp4/Dockerfile) | spring 7.1.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.1.1-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.1.1/24.03-lts-sp4/Dockerfile) | spring 7.1.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.0.10-oe2403sp4](https://atomgit.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.0.10/24.03-lts-sp4/Dockerfile) | spring 7.0.10 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.0.9-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.0.9/24.03-lts-sp4/Dockerfile) | spring-framework 7.0.9 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.0.3-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.0.3/24.03-lts-sp4/Dockerfile) | spring 7.0.3 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[7.0.3-oe2403sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/7.0.3/24.03-lts-sp3/Dockerfile) | spring 7.0.3 on openEuler 24.03-LTS-SP3 | amd64, arm64 |
|[6.2.11-oe2403sp2](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/6.2.11/24.03-lts-sp2/Dockerfile) | spring 6.2.11 on openEuler 24.03-LTS-SP2 | amd64, arm64 |
| [6.2.6-oe2403sp1](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/6.2.6/24.03-lts-sp1/Dockerfile)   | Spring Framework 6.2.6 on openEuler 24.03-LTS-SP1  | amd64, arm64  |
| [6.2.10-oe2403sp2](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/spring-framework/6.2.10/24.03-lts-sp2/Dockerfile) | Spring Framework 6.2.10 on openEuler 24.03-LTS-SP2 | amd64, arm64  |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/spring-framework` image from docker

	```bash
	docker pull openeuler/spring-framework:{Tag}
	```
    
- Start a spring-framework instance
    ```bash
    docker run --rm openeuler/spring-framework:{Tag}
    ```
	If instance started successfully you will receive a "Hello, Spring Framework!" reply.

- To get an interactive shell

	```bash
	docker run -it --rm openeuler/spring-framework:{Tag} bash
	```
 
# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).