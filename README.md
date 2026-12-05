# Photosynthetic and electro-agriculture bridge food security and grid evolution — model code

MATLAB code for the article *Photosynthetic and electro-agriculture bridge food security and grid evolution* (Liu, Sun, Chen, Sun, Yang & Chen). The model couples photosynthetic agriculture, electro-agriculture (CO₂ electrosynthesis of starch) and multi-level power grids in China and the United States from 2026 to 2050. The processed inputs and selected results are in the companion data package.

## Requirements

- MATLAB R2022b or later with the Optimization Toolbox (`linprog`).
- Parallel Computing Toolbox (optional; the code runs serially without it).
- Python 3 with NumPy and SciPy (optional, for the checks in `checks/`).

## Quick start

1. Unpack the companion data package. Copy the contents of its `data/` directory into this repository’s existing `data/` directory, preserving subdirectories. From the repository root, check that `data/regions.csv` and `data/geo/` exist. Create `results/` if needed and copy the package’s `results/event_durations.csv` to `results/event_durations.csv` in this repository. Figures 2 and 3 read that file.
2. To redraw the article figures from the archived run, copy the dataset’s `results/results_all.mat` into the repository’s `results/` directory alongside `event_durations.csv`. Open MATLAB in the repository root and run `replot`. The dataset’s `results/figs/` directory also contains eight PNGs for direct viewing.
3. To run a new simulation, run `main` from the repository root. The script runs steps 1–20. With `C.runMode = 'full'` in `config/ap_config.m`, a full run takes about 3–4 h on 8 cores. Completed steps are stored as checkpoints in `results/`, and the run writes its own `results/results_all.mat`.
4. After a simulation, run `ap_base_year('data','results')` to compare the first simulated year with the 2024 statistics (Supplementary Table 10).

## Workflow of `main.m`

| Step | Content |
|---|---|
| 1–3 | Configuration, regional data and parameters. Planting responses are fitted when `data/agri_panel.mat` is present |
| 4 | Historical back-test of planting behaviour (2010–2024), when `data/hist.mat` is present |
| 5 | Cost decomposition of electro-agriculture |
| 6–8 | Core pathways S00–S37 with the exact grid model and cross-regional coordination; summary of indicators |
| 9 | Weather ensemble (ten weather sequences per core pathway) |
| 10 | Four supply–demand states; event duration, stock and load-range test |
| 11 | Share–speed scan of transfer pathways; grid impact at node, provincial/state and national level |
| 12 | Summary checks of the main findings |
| 13–15 | Training samples, dual-constrained world model and value-function planning |
| 16 | Planning schemes S0–S6 |
| 17 | In full mode, the world model evaluates a fixed-seed sample of 400 of the 20,736 factor combinations. The exact model checks six of the sampled combinations |
| 18 | Global sensitivity analysis |
| 19–20 | Figures and saving of all results |

The authors confirm that the article run used the parameter library’s default planting responses in STEP 3 and skipped the historical back-test in STEP 4. The two optional input files were unused in that run. Supplementary Table 10 compares the first simulated year of S00 with 2024 statistics. After a run, use `ap_base_year('data','results')` to reproduce that comparison.

## Repository structure

| Folder | Content |
|---|---|
| `config/` | Global settings |
| `params/` | Parameter library with sources, and scenario adjustments |
| `io/` | Reading of input data; construction of event profiles and yield anomalies from hourly and panel data |
| `model/` | Grid linear programme, electro-agriculture process and cost, maize and starch markets, processing plants, institutions, water balance, cross-regional coordination |
| `sim/` | Pathway definitions and year-by-year co-evolution |
| `learn/` | Dual-constrained world model, sampling and training |
| `plan/` | Value-function learning and cross-entropy planning |
| `exp/` | Weather ensemble, duration test, four states, share–speed scan, planning schemes, factorial scan, sensitivity, back-test |
| `analysis/` | Summary of indicators and findings |
| `plot/` | Figures of the article and Supplementary Information |
| `util/` | Parallel execution and checkpoints |
| `checks/` | Independent Python checks of the grid LP and its duals, market clearing, coordination, gradients and critical duration |
| `data/` | Destination for the contents of the companion package’s `data/` directory |

`io/ap_read_real_data.m` reads `crops.csv` using the source region names and four crop labels in model-column order (玉米, 大豆, 小麦, 经济作物). For Figures 2 and 3, `plot/ap_region_indices.m` maps the result tables’ region labels to the same region order as `regions.csv`. It accepts names from the `name` and `name_en` columns and the archived “consumption zone” labels for the four demand regions.

## Outputs

`main` writes to `results/`: annual indicators of each pathway (`series_Sxx.csv`), the duration test (`duration.csv`), weather ensemble, share–speed scan, planning schemes, factorial scan, sensitivity analysis, summary checks (`findings7.csv`), figures in `results/figs/` and all results in `results/results_all.mat`. Pathway identifiers follow Supplementary Table 6 of the article and planning schemes Supplementary Table 8.

## Data

The companion dataset, *Input and result data for “Photosynthetic and electro-agriculture bridge food security and grid evolution”* (v1.0.0), provides regional inputs, hourly event profiles, yield anomalies, map boundaries, elevation, the full-run MAT file, result tables and figure PNGs. Its README lists the files and the figures or tables they support. [Dataset DOI 10.5281/zenodo.24853536](https://doi.org/10.5281/zenodo.24853536)

## Licence

MIT licence (see `LICENSE`).

## Acknowledgements

This work was supported by the National Key R&D Program of China (2022YFB2403000), the Smart Grid National Science and Technology Major Project (2030) (2025ZD0805500), the Natural Science Foundation of Jilin Province (YDZJ202601ZYTS201), the Postdoctoral Fund of POWERCHINA Guiyang Engineering Corporation Limited (YJBSXM260002) and the Guizhou Provincial Department of Science and Technology (Qiankehe Zhongda [2026]019 and BSH[2023]001).

## Citation

Cite the article for the scientific results. For use of the model or analysis scripts, cite Liu, Y., Sun, G., Chen, B., Sun, P., Yang, M. & Chen, Z., *Model code for “Photosynthetic and electro-agriculture bridge food security and grid evolution”*, v1.0.0, Zenodo. [Software DOI 10.5281/zenodo.24854145](https://doi.org/10.5281/zenodo.24854145)

For use of the processed inputs or archived results, also cite the companion dataset using its own citation file. [Software citation metadata](CITATION.cff) · [GitHub repository](https://github.com/NEEPU-EnergySystems/electro-agriculture-grid)
