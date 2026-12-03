#include "matmul.cuh"
#include <cuda_runtime.h>

#include <iostream>
#include <iomanip>
#include <cstdlib>

#define CUDA_CHECK(call)                                      \
    do {                                                      \
        cudaError_t err = call;                               \
        if (err != cudaSuccess) {                             \
            std::cerr << "CUDA error: "                       \
                      << cudaGetErrorString(err) << std::endl; \
            std::exit(EXIT_FAILURE);                          \
        }                                                     \
    } while (0)

// Function pointer type for the three matrix multiplication functions
template <typename T>
using MatmulFunction = void (*)(const T *, const T *, T *,
                                unsigned int, unsigned int);

// Test one matrix multiplication function
template <typename T>
void run_test(unsigned int n, unsigned int block_dim,
              MatmulFunction<T> matmul_func) {

    size_t matrix_size = static_cast<size_t>(n) * n;
    size_t bytes = matrix_size * sizeof(T);

    T *A, *B, *C;

    // Allocate unified managed memory
    CUDA_CHECK(cudaMallocManaged(&A, bytes));
    CUDA_CHECK(cudaMallocManaged(&B, bytes));
    CUDA_CHECK(cudaMallocManaged(&C, bytes));

    // Initialize matrices
    for (size_t i = 0; i < matrix_size; i++) {
        A[i] = static_cast<T>((i % 7) + 1);
        B[i] = static_cast<T>((i % 5) + 1);
        C[i] = static_cast<T>(0);
    }

    // Make sure initialization is complete before timing
    CUDA_CHECK(cudaDeviceSynchronize());

    // Create CUDA events
    cudaEvent_t start, stop;
    CUDA_CHECK(cudaEventCreate(&start));
    CUDA_CHECK(cudaEventCreate(&stop));

    // Measure matrix multiplication
    CUDA_CHECK(cudaEventRecord(start));

    matmul_func(A, B, C, n, block_dim);

    CUDA_CHECK(cudaGetLastError());

    CUDA_CHECK(cudaEventRecord(stop));
    CUDA_CHECK(cudaEventSynchronize(stop));

    float milliseconds = 0.0f;
    CUDA_CHECK(cudaEventElapsedTime(&milliseconds, start, stop));

    // Print first element, last element, and execution time
    std::cout << C[0] << std::endl;
    std::cout << C[matrix_size - 1] << std::endl;
    std::cout << std::fixed << std::setprecision(3)
              << milliseconds << std::endl;

    // Clean up
    CUDA_CHECK(cudaEventDestroy(start));
    CUDA_CHECK(cudaEventDestroy(stop));

    CUDA_CHECK(cudaFree(A));
    CUDA_CHECK(cudaFree(B));
    CUDA_CHECK(cudaFree(C));
}

int main(int argc, char *argv[]) {

    if (argc != 3) {
        std::cerr << "Usage: ./task1 n block_dim" << std::endl;
        return EXIT_FAILURE;
    }

    unsigned int n = std::atoi(argv[1]);
    unsigned int block_dim = std::atoi(argv[2]);

    if (n == 0 || block_dim == 0) {
        std::cerr << "n and block_dim must be positive integers."
                  << std::endl;
        return EXIT_FAILURE;
    }

    // Test integer matrix multiplication
    run_test<int>(n, block_dim, matmul_1);

    // Test float matrix multiplication
    run_test<float>(n, block_dim, matmul_2);

    // Test double matrix multiplication
    run_test<double>(n, block_dim, matmul_3);

    return EXIT_SUCCESS;
}
