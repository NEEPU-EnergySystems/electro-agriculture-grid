# Photosynthetic and electro-agriculture bridge food security and grid evolution

This MATLAB model asks how much firm generating capacity a region can spare when maize processors take over starch production during a power shortage, and how much of a crop shortfall electricity-based starch synthesis can cover. It links annual decisions about planting, processing and CO₂-based starch production to hourly grid dispatch during winter spells of low wind and solar output and during summer heat and drought. The study follows 20 regions in China and 20 in the United States from 2026 to 2050 (Liu, Sun, Chen, Sun, Yang, Teng & Chen).

| Study material | Contents | Release and archive |
| --- | --- | --- |
| Software | MATLAB model, scenario definitions, plotting routines and independent Python checks | [Software v1.0.1](https://github.com/NEEPU-EnergySystems/electro-agriculture-grid/releases/tag/v1.0.1) · [All software versions on Zenodo](https://doi.org/10.5281/zenodo.24854144) |
| Companion dataset | Processed inputs, full-run MATLAB output, result tables and eight figure PNGs (122 MB ZIP) | [Dataset v1.0.0](https://doi.org/10.5281/zenodo.24853536) |

## View or redraw the figures

**To view the article figures**, open `results/figs/` in the extracted dataset. It contains Figures 2–6 and Supplementary Figures 1–3 as PNGs. The CSV tables in `results/` can also be read directly, without MATLAB.

**To redraw them**, extract the software and dataset in separate directories. Use the software directory containing `main.m` as the MATLAB current folder. Copy the following three items from the dataset, keeping their paths relative to the software root. Create `results/` there if needed.

| Copy from the dataset | What the plotting code reads |
| --- | --- |
| `data/geo/` | Regional boundaries and terrain for the maps |
| `results/results_all.mat` | The saved model run, including regional trajectories, ensemble members and sample-level predictions |
| `results/event_durations.csv` | Observed low-wind, low-solar spell lengths for Figures 2 and 3 |

Run the following command in MATLAB.

```matlab
replot
```

The figures are written to `results/figs/` as 600 dpi PNGs, PDFs and editable MATLAB FIG files. For example, Figure 3 produces `Fig3_duration_threshold.png`. The v1.0.0 dataset contains the original article PNGs. Software v1.0.1 redraws the same saved run with updated figure layouts, labels and export margins. The plotting entry point uses the saved simulation and initialises the solver options through Optimization Toolbox. [Plotting entry point](replot.m) · [Figure routines](plot/ap_plot_all.m)

## Run the model

The project specifies MATLAB R2022b as its minimum release. The archived run used R2024a. Optimization Toolbox supplies `linprog` for the grid and market models. With Parallel Computing Toolbox, the default configuration requests eight process workers. A serial run is also supported.

1. In a fresh copy of the software, copy the **contents** of the dataset’s `data/` directory into the software’s `data/` directory. Check that `data/regions.csv` is present. Create `results/` at the software root and copy the dataset’s `results/event_durations.csv` there for the final plotting step. [Input files and placement](data/README.md)
2. Choose `C.runMode` in `config/ap_config.m`. Use a separate working copy for each mode or set of inputs. Both modes write to `results/`, and some stages reuse checkpoints already present there. [Run configuration](config/ap_config.m)
3. From the software root, run `main` in MATLAB. It writes annual pathway tables, experiment summaries and figures, then saves the complete run as `results/results_all.mat`. The run log in `results/` records the mode and elapsed time. [Simulation entry point](main.m)

| Configuration | Simulated years | Core pathways | Weather sequences per pathway | Factor combinations sampled / checked with the exact model |
| --- | --- | ---: | ---: | ---: |
| `quick` · reduced run | 2026–2044 | 14 | 2 | 12 / 1 |
| `full` · article configuration (default) | 2026–2050 | 38 | 10 | 400 / 6 |

The configuration gives approximate eight-core runtimes of 20–30 minutes for `quick` and 3–4 hours for `full`. These are the authors’ estimates. Timing depends on hardware and which stages reuse checkpoints. The full run draws its 400 cases from 20,736 possible combinations. Its weather sequences draw on 20 weather years (2004–2023).

## Locate a result

The filenames below are relative to `results/` in the companion dataset. Its README includes a column dictionary with units and a more detailed index of figures and tables.

| Article item | Where to look |
| --- | --- |
| Figures 2–3 · siting and event duration | `event_durations.csv` gives observed spell lengths. `duration.csv` gives simulated responses by event length, region and operating assumptions. [Figure 2 code](plot/ap_plot_terrain.m) · [Figure 3 code](plot/ap_plot_duration.m) |
| Figures 4–6 · weather, processing history and grid impacts | `series_S00.csv` through `series_S37.csv` give annual national indicators. `weather_ensemble.csv` summarises weather variation. Regional trajectories used in the maps are in `results_all.mat`. |
| Supplementary Figures 1a and 2a · model predictions and sensitivity | In `results_all.mat`, `WMrep(1).dual.Ftrue` and `WMrep(1).dual.Fpred` contain 225 paired capacity estimates. `GSA.X` and `GSA.out` hold the inputs and outputs for 300 sensitivity samples. |
| Supplementary Tables 6 and 8 · pathways and planning | `scenarios.csv` indexes the 38 pathways, with S00 as the reference without electro-agriculture. `ablation.csv` compares seven planning schemes, S0–S6. [Scenario definitions](sim/ap_scenarios.m) · [Planning comparison](exp/ap_exp_ablation.m) |
| Supplementary Table 10 · base-year consistency | `base_year.csv` compares S00 maize area and price in 2026 with 2024 statistics. The reference for the starch supply-to-demand ratio is 1. |

To recalculate Supplementary Table 10 independently, prepare the regional, crop and price CSVs as above and copy the archived `series_S00.csv` into the software’s `results/` directory, or use the one produced by `main`. Run the following from the software root.

```matlab
addpath('analysis')
T = ap_base_year('data','results');
```

This writes `results/base_year.csv`. As a check against the archive, the maize-area deviations round to **+0.45% for China and −0.62% for the United States**. The article run used the parameter library’s default planting responses and skipped the optional historical back-test. [Base-year calculation](analysis/ap_base_year.m)

## Model components and numerical checks

| Component | Implementation |
| --- | --- |
| Inputs and assumptions | [Regional data readers](io/) · [Parameter library](params/) · [Global configuration](config/ap_config.m) |
| Yearly decisions and grid adequacy | [Pathway simulation](sim/ap_run_trajectory.m) · [Maize and starch markets](model/) · [Hourly grid programme](model/ap_grid_lp.m) · [Regional firm-capacity calculation](model/ap_guarantee.m) |
| Learning and planning | [Grid surrogate and training samples](learn/) · [Value-function learning and policy search](plan/) · [Experiments](exp/) |
| Indicators and figures | [Analysis routines](analysis/) · [Plotting routines](plot/) |

Five Python scripts exercise individual calculations on small, self-contained examples. They cover grid dispatch and its duals, market clearing, cross-regional coordination, the event-duration threshold and the gradient of the surrogate model’s training loss. With Python 3 and NumPy installed, run the gradient example from the software root. The other four checks also require SciPy. [Numerical checks](checks/)

```sh
python3 checks/mlp_grad_check.py
```

The script prints the maximum relative difference between analytical and finite-difference gradients for its fixed example (approximately `5.6e-8`).

## Citation and licences

Cite the article for the scientific findings. To identify the material used in an analysis, cite the relevant versioned record by Yuqian Liu, Guojian Sun, Bairu Chen, Peng Sun, Mao Yang, Yun Teng and Zhe Chen.

- **Software.** *Model code for “Photosynthetic and electro-agriculture bridge food security and grid evolution”*, v1.0.1. MIT licence. [Versioned GitHub release](https://github.com/NEEPU-EnergySystems/electro-agriculture-grid/releases/tag/v1.0.1) · [All software versions on Zenodo](https://doi.org/10.5281/zenodo.24854144) · [Citation metadata](CITATION.cff) · [Licence](LICENSE)
- **Data.** *Input and result data for “Photosynthetic and electro-agriculture bridge food security and grid evolution”*, v1.0.0. CC BY 4.0. See the dataset README for attribution and terms for third-party sources. [Dataset DOI](https://doi.org/10.5281/zenodo.24853536)

## Acknowledgements

This work was supported by the National Key R&D Program of China (2022YFB2403000), the Smart Grid National Science and Technology Major Project (2030) (2025ZD0805500), the Natural Science Foundation of Jilin Province (YDZJ202601ZYTS201), the Postdoctoral Fund of POWERCHINA Guiyang Engineering Corporation Limited (YJBSXM260002) and the Guizhou Provincial Department of Science and Technology (Qiankehe Zhongda [2026]019 and BSH[2023]001).
