#!/bin/bash
#SBATCH -J strong_scaling_test
#SBATCH -N 2
#SBATCH -t 00:20:00
#SBATCH -p standard

cd $HOME/final
scontrol show hostnames $SLURM_NODELIST > hostfile

for run in 1 2 3; do

    echo "Running with 8 processes on data_64_64_64_3.bin"
    mpirun -np 8 -ppn 8 ./src data_64_64_64_3.bin 2 2 2 64 64 64 3 output_64_64_64_3_8_run${run}.txt

    echo "Running with 16 processes on data_64_64_64_3.bin"
    mpirun -np 16 -ppn 16 ./src data_64_64_64_3.bin 4 2 2 64 64 64 3 output_64_64_64_3_16_run${run}.txt

    echo "Running with 32 processes on data_64_64_64_3.bin"
    mpirun -np 32 -ppn 32 ./src data_64_64_64_3.bin 4 4 2 64 64 64 3 output_64_64_64_3_32_run${run}.txt

    echo "Running with 64 processes on data_64_64_64_3.bin"
    mpirun -np 64 -ppn 32 ./src data_64_64_64_3.bin 4 4 4 64 64 64 3 output_64_64_64_3_64_run${run}.txt

    echo "Running with 8 processes on data_64_64_96_7.bin"
    mpirun -np 8 -ppn 8 ./src data_64_64_96_7.bin 2 2 2 64 64 96 7 output_64_64_96_7_8_run${run}.txt

    echo "Running with 16 processes on data_64_64_96_7.bin"
    mpirun -np 16 -ppn 16 ./src data_64_64_96_7.bin 4 2 2 64 64 96 7 output_64_64_96_7_16_run${run}.txt

    echo "Running with 32 processes on data_64_64_96_7.bin"
    mpirun -np 32 -ppn 32 ./src data_64_64_96_7.bin 4 4 2 64 64 96 7 output_64_64_96_7_32_run${run}.txt

    echo "Running with 64 processes on data_64_64_96_7.bin"
    mpirun -np 64 -ppn 32 ./src data_64_64_96_7.bin 4 4 4 64 64 96 7 output_64_64_96_7_64_run${run}.txt

done

echo "All tests completed."
echo "Job finished at: $(date)"

