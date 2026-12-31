#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_import_and_version() {
    local out
    out="$(python3 -c 'import onnx; print(onnx.__version__)' 2>&1)"
    if [ "${out}" != "${EXPECTED_VERSION}" ]; then
        echo "FAIL: expected onnx version ${EXPECTED_VERSION}, got: ${out}"
        return 1
    fi
    echo "PASS: onnx reports version ${out}"
    return 0
}

test_model_roundtrip_and_shape_inference() {
    local out
    out="$(python3 - <<'PY' 2>&1
import numpy as np
import onnx
from onnx import TensorProto, helper, shape_inference
from onnx.reference import ReferenceEvaluator

x = helper.make_tensor_value_info("x", TensorProto.FLOAT, [2, 3])
y = helper.make_tensor_value_info("y", TensorProto.FLOAT, [2, 3])
w = helper.make_tensor("w", TensorProto.FLOAT, [3], [1.0, 2.0, 3.0])
node = helper.make_node("Add", ["x", "w"], ["y"])
graph = helper.make_graph([node], "add_graph", [x], [y], [w])
model = helper.make_model(graph, opset_imports=[helper.make_opsetid("", 21)])
onnx.checker.check_model(model)
data = model.SerializeToString()
loaded = onnx.load_from_string(data)
inferred = shape_inference.infer_shapes(loaded)
dim = inferred.graph.output[0].type.tensor_type.shape.dim[1].dim_value
result = ReferenceEvaluator(loaded).run(None, {"x": np.ones((2, 3), dtype=np.float32)})[0]
expected = np.array([[2.0, 3.0, 4.0], [2.0, 3.0, 4.0]], dtype=np.float32)
if dim != 3 or not np.allclose(result, expected):
    raise SystemExit("model check failed: dim=%s result=%s" % (dim, result.tolist()))
print("ADD_ROUNDTRIP_OK", dim)
PY
)"
    if printf '%s' "${out}" | grep -q "ADD_ROUNDTRIP_OK 3"; then
        echo "PASS: onnx model serialization, checker, shape inference and evaluation work"
        return 0
    fi
    echo "FAIL: onnx model functional test failed: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0
    test_import_and_version || failures=$((failures + 1))
    test_model_roundtrip_and_shape_inference || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
