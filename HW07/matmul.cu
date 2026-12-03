
#include "matmul.cuh"
#include <cuda_runtime.h>

// Tiled matrix multiplication kernel
template <typename T>
__global__ void matmul_kernel(const T *A, const T *B, T *C,
                              unsigned int n) {
    unsigned int tx = threadIdx.x;
    unsigned int ty = threadIdx.y;

    unsigned int row = blockIdx.y * blockDim.y + ty;
    unsigned int col = blockIdx.x * blockDim.x + tx;

    unsigned int tile_size = blockDim.x;

    // Dynamically allocated shared memory for A and B tiles
    extern __shared__ char shared_mem[];

    T *As = reinterpret_cast<T *>(shared_mem);
    T *Bs = As + tile_size * tile_size;

    T sum = 0;

    unsigned int num_tiles = (n + tile_size - 1) / tile_size;

    for (unsigned int tile = 0; tile < num_tiles; tile++) {

        unsigned int a_col = tile * tile_size + tx;
        unsigned int b_row = tile * tile_size + ty;

        // Load tiles from global memory into shared memory
        if (row < n && a_col < n) {
            As[ty * tile_size + tx] = A[row * n + a_col];
        } else {
            As[ty * tile_size + tx] = 0;
        }

        if (b_row < n && col < n) {
            Bs[ty * tile_size + tx] = B[b_row * n + col];
        } else {
            Bs[ty * tile_size + tx] = 0;
        }

        // Ensure all threads have loaded their tiles
        __syncthreads();

        // Compute partial dot product using shared memory
        for (unsigned int k = 0; k < tile_size; k++) {
            sum += As[ty * tile_size + k] *
                   Bs[k * tile_size + tx];
        }

        // Ensure all threads finish before loading the next tiles
        __syncthreads();
    }

    // Write result to global memory
    if (row < n && col < n) {
        C[row * n + col] = sum;
    }
}

// Host function to launch tiled matrix multiplication
template <typename T>
void matmul(const T *A, const T *B, T *C,
            unsigned int n, unsigned int block_dim) {

    dim3 threads(block_dim, block_dim);

    dim3 blocks(
        (n + block_dim - 1) / block_dim,
        (n + block_dim - 1) / block_dim
    );

    size_t shared_memory_size =
        2 * block_dim * block_dim * sizeof(T);

    matmul_kernel<T><<<blocks, threads, shared_memory_size>>>(
        A, B, C, n
    );

    cudaDeviceSynchronize();
}

// Required wrapper functions
__host__ void matmul_1(const int *A, const int *B, int *C,
                       unsigned int n, unsigned int block_dim) {
    matmul<int>(A, B, C, n, block_dim);
}

__host__ void matmul_2(const float *A, const float *B, float *C,
                       unsigned int n, unsigned int block_dim) {
    matmul<float>(A, B, C, n, block_dim);
}

__host__ void matmul_3(const double *A, const double *B, double *C,
                       unsigned int n, unsigned int block_dim) {
    matmul<double>(A, B, C, n, block_dim);
}
