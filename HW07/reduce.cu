
#include "reduce.cuh"
#include <cuda_runtime.h>

__global__ void reduce_kernel(float *g_idata, float *g_odata,
                              unsigned int n) {
    extern __shared__ float sdata[];

    unsigned int tid = threadIdx.x;
    unsigned int i = blockIdx.x * (blockDim.x * 2) + tid;

    // First add during global memory load
    float sum = 0.0f;

    if (i < n) {
        sum += g_idata[i];
    }

    if (i + blockDim.x < n) {
        sum += g_idata[i + blockDim.x];
    }

    sdata[tid] = sum;
    __syncthreads();

    // Sequential addressing reduction
    for (unsigned int s = blockDim.x / 2; s > 0; s >>= 1) {
        if (tid < s) {
            sdata[tid] += sdata[tid + s];
        }
        __syncthreads();
    }

    // Write this block's partial sum
    if (tid == 0) {
        g_odata[blockIdx.x] = sdata[0];
    }
}

__host__ void reduce(float **input, float **output, unsigned int N,
                     unsigned int threads_per_block) {

    unsigned int current_n = N;
    float *current_input = *input;
    float *current_output = *output;

    while (current_n > 1) {

        // Each thread processes up to two elements
        unsigned int elements_per_block = threads_per_block * 2;

        unsigned int num_blocks =
            (current_n + elements_per_block - 1) / elements_per_block;

        reduce_kernel<<<num_blocks, threads_per_block,
                        threads_per_block * sizeof(float)>>>(
            current_input, current_output, current_n);

        cudaDeviceSynchronize();

        current_n = num_blocks;

        // Swap input and output buffers for the next iteration
        float *temp = current_input;
        current_input = current_output;
        current_output = temp;
    }

    // Ensure the final sum is stored in the original input array
    if (current_input != *input) {
        cudaMemcpy(*input, current_input, sizeof(float),
                   cudaMemcpyDeviceToDevice);
    }

    cudaDeviceSynchronize();
}
