#!/bin/bash
# Entry point for the openEuler TensorFlow Serving image.
#
# Without arguments (or with only flags) the model server is started with the
# upstream defaults: gRPC on 8500, REST on 8501 and the model mounted at
# ${MODEL_BASE_PATH}/${MODEL_NAME}. Passing a command runs that command instead.
set -e

if [ "$#" -gt 0 ] && [ "${1#-}" = "$1" ]; then
    exec "$@"
fi

MODEL_BASE_PATH="${MODEL_BASE_PATH:-/models}"
MODEL_NAME="${MODEL_NAME:-model}"

exec /usr/local/bin/tensorflow_model_server \
    --port=8500 \
    --rest_api_port=8501 \
    --model_name="${MODEL_NAME}" \
    --model_base_path="${MODEL_BASE_PATH}/${MODEL_NAME}" \
    "$@"
