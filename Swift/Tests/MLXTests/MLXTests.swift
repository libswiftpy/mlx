import Python
import Testing
import mlx

@Suite @MainActor
struct MLXTests {
    @Test func runsOnTheGPUAndImportsThePythonPackage() throws {
        PyRuntime.additionalModules = [.mlx]
        try PyRuntime.initialize()
        let code = try PythonCompiler.compile("""
        import mlx.core as mx
        import mlx.nn as nn
        linear = nn.Linear(2, 2)
        doubled = mx.multiply(mx.array([1.0, 2.0, 3.0]), 2, stream=mx.gpu).sum().item()
        """)
        try PyRuntime.execute(code)
        #expect(try PyRuntime.evaluate("doubled") == "12.0")
    }
}
