#!/usr/bin/env zsh

#SBATCH -p instruction
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=12G
#SBATCH --job-name=Task2
#SBATCH --output=Task2.out
#SBATCH --error=Task2.err
#SBATCH --time=0-00:30:00
#SBATCH --gpus-per-task=1

module load nvidia/cuda

nvcc task2.cu reduce.cu -Xcompiler -O3 -Xcompiler -Wall -Xptxas -O3 -std=c++17 -o task2

for block_dim in 1024 512
do
    echo "Block dimension: $block_dim"

    for exponent in {10..30}
    do
        n=$((2**exponent))

        echo "n = $n, block_dim = $block_dim"
        ./task2 $n $block_dim
    done
done
