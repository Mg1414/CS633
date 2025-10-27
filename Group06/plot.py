#!/usr/bin/env python3
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns

# Read the results CSV file
data = pd.read_csv('scaling_results.csv')

plt.figure(figsize=(10, 6))
sns.set(style="whitegrid")

# x-axis: Number of Processes, y-axis: Runtime, and separate boxes for each dataset
ax = sns.boxplot(x='processes', y='runtime', hue='dataset', data=data,
                 palette={'data_64_64_64_3': 'blue', 'data_64_64_96_7': 'green'})

ax.set_xlabel('Number of Processes', fontsize=12)
ax.set_ylabel('Runtime (seconds)', fontsize=12)
ax.set_title('Strong Scaling Performance', fontsize=14)
ax.set_xticks([0, 1, 2, 3])  # Note: these correspond to positions on the plot
ax.set_xticklabels([8, 16, 32, 64])
plt.legend(title='Dataset')

plt.tight_layout()
plt.savefig('strong_scaling_boxplot.png')
plt.show()

