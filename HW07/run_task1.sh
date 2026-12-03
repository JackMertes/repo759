#!/usr/bin/env zsh

#SBATCH -p instruction
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=12G
#SBATCH --job-name=Task1
#SBATCH --output=Task1.out
#SBATCH --error=Task1.err
#SBATCH --time=0-00:10:00
#SBATCH --gpus-per-task=1

module load nvidia/cuda

nvcc task1.cu matmul.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std=c++17 -o task1

for block_dim in 32 16
do
    echo "Block dimension: $block_dim"

    for exponent in {5..14}
    do
        n=$((2**exponent))

        echo "n = $n, block_dim = $block_dim"
        ./task1 $n $block_dim
    done
done
