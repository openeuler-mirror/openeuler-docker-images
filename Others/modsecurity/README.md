# Quick reference

- The official ModSecurity docker image.

- Maintained by: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative).

- Where to get help: [openEuler CloudNative SIG](https://gitcode.com/openeuler/cloudnative), [openEuler](https://gitcode.com/openeuler/community).

# ModSecurity | openEuler
Current ModSecurity docker images are built on the [openEuler](https://repo.openeuler.org/). This repository is free to use and exempted from per-user rate limits.

Libmodsecurity is one component of the ModSecurity v3 project. The library
codebase serves as an interface to ModSecurity Connectors taking in web traffic
and applying traditional ModSecurity processing. In general, it provides the
capability to load/interpret rules written in the ModSecurity SecRules format
and apply them to HTTP content provided by your application via Connectors.

Learn more on [ModSecurity Project – Open-Source Web Application Firewall](https://www.modsecurity.org/).

# Supported tags and respective Dockerfile links
The tag of each `modsecurity` docker image is consist of the version of `modsecurity` and the version of basic image. The details are as follows

|    Tag   |  Currently  |   Architectures  |
|----------|-------------|------------------|
|[3.0.18-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/modsecurity/3.0.18/24.03-lts-sp4/Dockerfile) | modsecurity 3.0.18 on openEuler 24.03-LTS-SP4 | amd64, arm64 |
|[3.0.19-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/Others/modsecurity/3.0.19/24.03-lts-sp4/Dockerfile) | modsecurity 3.0.19 on openEuler 24.03-LTS-SP4 | amd64, arm64 |

# Usage
In this usage, users can select the corresponding `{Tag}` based on their requirements.

- Pull the `openeuler/modsecurity` image from docker

	```bash
	docker pull openeuler/modsecurity:{Tag}
	```

- Validate a SecRule with `modsec-rules-check`

	```bash
	docker run --rm openeuler/modsecurity:{Tag} \
	    modsec-rules-check 'SecRule ARGS "@contains attack" "id:1001,phase:2,deny,status:403"'
	```

- Start a long-running container for exploration

	```bash
	docker run -d --name my-modsecurity openeuler/modsecurity:{Tag} sleep infinity
	```

- View the container logs

	```bash
	docker logs -f my-modsecurity
	```

- Get an interactive shell

	```bash
	docker exec -it my-modsecurity bash
	```

- Check the installed libmodsecurity version

	```bash
	docker run --rm openeuler/modsecurity:{Tag} pkg-config --modversion modsecurity
	```

- Compile and run a C program using libmodsecurity

	```c
	#include <stdio.h>
	#include "modsecurity/modsecurity.h"
	#include "modsecurity/rules_set.h"
	#include "modsecurity/transaction.h"

	int main(void)
	{
	    ModSecurity *modsec = msc_init();
	    RulesSet *rules = msc_create_rules_set();
	    Transaction *transaction = msc_new_transaction(modsec, rules, NULL);

	    msc_process_connection(transaction, "127.0.0.1", 12345, "127.0.0.1", 80);
	    msc_process_uri(transaction, "/", "HTTP/1.1", "1.1");
	    msc_process_request_headers(transaction);
	    printf("ModSecurity transaction processed\n");

	    msc_transaction_cleanup(transaction);
	    msc_rules_cleanup(rules);
	    msc_cleanup(modsec);
	    return 0;
	}
	```

	Compile and run it with pkg-config inside the container:

	```bash
	docker run --rm -v "$(pwd)":/work -w /work openeuler/modsecurity:{Tag} \
	    sh -c 'gcc $(pkg-config --cflags modsecurity) example.c -o example $(pkg-config --libs modsecurity) && ./example'
	```

# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
