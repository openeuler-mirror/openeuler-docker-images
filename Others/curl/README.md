# Quick reference

- The official curl docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# curl | openEuler
Current curl docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

curl is a command-line tool for transferring data from or to a server using URLs. It supports these protocols: DICT, FILE, FTP, FTPS, GOPHER, GOPHERS, HTTP, HTTPS, IMAP, IMAPS, LDAP, LDAPS, MQTT, MQTTS, POP3, POP3S, RTSP, SCP, SFTP, SMTP, SMTPS, TELNET, TFTP, WS and WSS.

Learn more on [curl](https://curl.se/).

# Supported tags and respective Dockerfile links
The tag of each `curl` docker image is consist of the version of `curl` and the version of basic image. The details are as follows

| Tag | Currently | Architectures |
|-----|-----------|---------------|
|[8.24.0-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/curl/8.24.0/24.03-lts-sp4/Dockerfile) | curl 8.24.0 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/curl` image from docker

	```bash
	docker pull openeuler/curl:{Tag}
	```

- Run with an interactive shell

    You can start the container with an interactive shell to use curl.
    ```
    docker run -it --rm openeuler/curl:{Tag} bash
    ```

- Fetch a URL with curl

    Fetch the curl home page and print the response headers:
    ```
    docker run --rm openeuler/curl:{Tag} curl -I https://curl.se/
    ```

- Start a long-running container for exploration

    ```
    docker run -d --name my-curl openeuler/curl:{Tag} sleep infinity
    ```

- View the container logs

    ```
    docker logs -f my-curl
    ```

- Run curl inside the running container

    ```
    docker exec -it my-curl curl --version
    ```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
