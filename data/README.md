# Model data

Download and unpack the v1.0.0 dataset. Copy the **contents** of `electro-agriculture-grid-data/data/` into this directory, keeping `geo/` and `sources/` intact. After copying, `regions.csv` should sit beside this README at `data/regions.csv` relative to the code repository root. [Dataset v1.0.0 on Zenodo](https://doi.org/10.5281/zenodo.24853536)

| Files in this directory | Use |
|---|---|
| `regions.csv`, `crops.csv`, `prices.csv` | Required by `main` for regional characteristics, crop areas, yields, costs and prices. |
| `profiles.mat`, `yield_anomaly.mat` | Required by `main` for hourly load, wind and solar profiles, seasonal hydropower factors and crop yield anomalies for 2004–2023. |
| `geo/` | Boundaries and elevation used by the map figures. |
| `field_sources.csv`, `price_sources.csv`, `sources/` | Provenance for the inputs, including model defaults and manually compiled values. |

Keep the row order in `regions.csv`. Both MAT files use that order for their regional dimension. The crop reader joins `crops.csv` to the source names in the `name` column. Its four UTF-8 labels, in model order, are 玉米 (maize), 大豆 (soybean), 小麦 (wheat) and 经济作物 (other crops). Figures 2 and 3 match the event table’s region labels against `name` and `name_en`. The v1.0.0 dataset uses the English names, including the four labels ending in “(demand)”. Figure 3 uses the source-region names saved in `results_all.mat` for the duration scenarios. [Crop and region reader](../io/ap_read_real_data.m) · [Figure 3 plotting code](../plot/ap_plot_duration.m)

In `profiles.mat`, `hydroWin` and `hydroSum` set the seasonal energy budget for hydropower together with installed capacity and event duration. Typical weeks use the summer factor. The loader sets negative factors to zero, and the grid model limits hourly output to installed capacity. The dataset README documents which regions and weather years are affected.

Two inputs are optional. `agri_panel.mat` enables fitting of planting responses, and `hist.mat` enables the historical back-test. The article run used default planting-response parameters and skipped the back-test.

For Figures 2 and 3, copy the dataset’s `results/event_durations.csv` into `results/` at the code repository root. To redraw the article figures with `replot`, copy `results/results_all.mat` alongside that CSV. Create the destination directory if needed. [Run instructions](../README.md)
