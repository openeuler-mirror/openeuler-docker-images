# Quick reference

# euler-copilot-fast-inference-qwen | openEuler
An inference framework that can be used for large-scale CPU inference, based on the Kunpeng and openEuler basic image, containerized package after release, can be used for one-click deployment

# Supported tags and respective Dockerfile links
The tag of each euler-copilot-fast-inference-qwen docker image is consist of the version of euler-copilot-fast-inference-qwen and the version of basic image. The details are as follows

| Tags                                                         | Currently                                                    | Architectures |
| ------------------------------------------------------------ | ------------------------------------------------------------ | ------------- |
| [1.5-oe2403sp4](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/euler-copilot-fast-inference-qwen/1.5/24.03-lts-sp4/Dockerfile) | euler-copilot-fast-inference-qwen 1.5 on openEuler 24.03-lts-sp4 | amd64, arm64         |
| [1.5-oe2203sp3](https://gitcode.com/openeuler/openeuler-docker-images/blob/master/AI/euler-copilot-fast-inference-qwen/1.5/22.03-lts-sp3/Dockerfile) | euler-copilot-fast-inference-qwen 1.5 on openEuler 22.03-lts-sp3 | amd64, arm64         |

# Usage：
1. Start the container based on the application image
2. Access the /home/euler-copilot-fast-inference directory to get the inference process
3. Specify the large model path and execute the inference process
4. Specify the large model path as the first argument, using -i to specify the input prompt word
5. View model inference results
6. example
    download: |
      Due to the large size of euler-copilot-fast-inference image, it is recommended to pull it locally separately before starting the container:

      ```
        docker pull openeuler/euler-copilot-fast-inference-qwen:{Tag}
      ```
    
    usage: |
      - download[qwen1_5-7b-chat-q4_0.gguf](https://hf-mirror.com/Qwen/Qwen1.5-7B-Chat-GGUF/tree/main)
        ```
          wget https://hf-mirror.com/Qwen/Qwen1.5-7B-Chat-GGUF/resolve/main/qwen1_5-7b-chat-q4_0.gguf
        ```
      
      - start docker，copy weight file into docker，start inference
        ```
          # cd source code
          cd euler-copilot-fast-inference
          # start docker
          docker run --name **** -it -d --net=host --privileged=true --entrypoint=bash openeuler/euler-copilot-fast-inference-qwen:1.5-oe2403sp4
          docker run --name **** -it -d --net=host --privileged=true --entrypoint=bash openeuler/euler-copilot-fast-inference-qwen:1.5-oe2203sp3
          # start inference
          docker exec -it <name> bash
          cd /home/euler-copilot-fast-inference
          # example
          ./fast-llm qwen1_5-7b-chat-q4_0.gguf -t 0.0 -i "中国最高的山峰是?" -n 64
        ```
# Question and answering
If you have any questions or want to use some special features, please submit an issue or a pull request on [openeuler-docker-images](https://gitcode.com/openeuler/openeuler-docker-images).
