# Quick reference

- The official agent-browser docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# agent-browser | openEuler

agent-browser is a native Rust CLI that gives an AI agent a browser it can drive one command at a time. `snapshot` returns the page as compact text with a ref such as `@e1` for each element. The agent acts on a ref, reads the page again to check the result, and repeats. The browser stays open between commands, so each step is one short shell call.

Learn more on [agent-browser | Browser Automation for AI](https://agent-browser.dev).

# Supported tags and respective Dockerfile links

The tag of each agent-browser docker image is consist of the version of agent-browser and the version of basic image. The details are as follows

| Tags | Currently | Architectures |
|--|--|--|
|[0.45.1-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/agent-browser/0.45.1/24.03-lts-sp4/Dockerfile) | agent-browser 0.45.1 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage

This image provides the agent-browser command-line tool for browser automation. Chrome for Testing is preinstalled in the image.

## Pull the image

```bash
docker pull openeuler/agent-browser:{Tag}
```

## Run the container

Start a persistent container for interactive use:

```bash
docker run -dit --name agent-browser \
    --entrypoint /bin/bash \
    --shm-size=2g \
    -v "$PWD/workspace:/workspace" \
    openeuler/agent-browser:{Tag}
```

Run a one-shot command:

```bash
docker run --rm openeuler/agent-browser:{Tag} --version
```

## View logs

```bash
docker logs agent-browser
```

## Execute commands in the container

```bash
docker exec -it agent-browser agent-browser open example.com
docker exec -it agent-browser agent-browser snapshot -i
docker exec -it agent-browser agent-browser click @e1
docker exec -it agent-browser agent-browser get url
docker exec -it agent-browser agent-browser close
```

# Question and answering

If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
