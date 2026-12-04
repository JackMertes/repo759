
#include <iostream>
#include <cstdlib>
#include <ctime>
#include <cuda_runtime.h>
#include "reduce.cuh"

int main(int argc, char *argv[]) {

    if (argc != 3) {
        std::cerr << "Usage: ./task2 N threads_per_block" << std::endl;
        return 1;
    }

    unsigned int N = std::atoi(argv[1]);
    unsigned int threads_per_block = std::atoi(argv[2]);

    if (N == 0 || threads_per_block == 0 ||
        threads_per_block > 1024 ||
        (threads_per_block & (threads_per_block - 1)) != 0) {
        std::cerr << "Invalid N or threads_per_block" << std::endl;
        return 1;
    }

    // Allocate host input array
    float *h_input = new float[N];

    // Fill array with random numbers in [-1, 1]
    srand(static_cast<unsigned int>(time(nullptr)));

    for (unsigned int i = 0; i < N; i++) {
        h_input[i] = 2.0f * (static_cast<float>(rand()) / RAND_MAX) - 1.0f;
    }

    // Calculate number of blocks required for first reduction
    unsigned int num_blocks =
        (N + (threads_per_block * 2) - 1) / (threads_per_block * 2);

    // Allocate device input and output arrays
    float *d_input = nullptr;
    float *d_output = nullptr;

    cudaMalloc(&d_input, N * sizeof(float));
    cudaMalloc(&d_output, num_blocks * sizeof(float));

    // Copy input array to device
    cudaMemcpy(d_input, h_input, N * sizeof(float),
               cudaMemcpyHostToDevice);

    // Measure reduction execution time
    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    cudaEventRecord(start);

    reduce(&d_input, &d_output, N, threads_per_block);

    cudaEventRecord(stop);
    cudaEventSynchronize(stop);

    float milliseconds = 0.0f;
    cudaEventElapsedTime(&milliseconds, start, stop);

    // Copy final sum back to host
    float result = 0.0f;
    cudaMemcpy(&result, d_input, sizeof(float),
               cudaMemcpyDeviceToHost);

    // Print result and execution time
    std::cout << result << std::endl;
    std::cout << milliseconds << std::endl;

    // Free memory
    cudaFree(d_input);
    cudaFree(d_output);
    delete[] h_input;

    cudaEventDestroy(start);
    cudaEventDestroy(stop);

    return 0;
}
