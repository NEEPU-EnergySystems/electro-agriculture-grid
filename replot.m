%% Redraw figures only: reads results/results_all.mat without rerunning the model
%  Usage: open MATLAB in this folder and run replot
clear; clc; close all;
rootDir = fileparts(mfilename('fullpath'));
addpath(genpath(rootDir));
C0 = ap_config(rootDir);
f = fullfile(C0.outDir, 'results_all.mat');
if ~exist(f, 'file'); error('%s not found; run main first', f); end
fprintf('Reading %s ...\n', f);
load(f);
C.dataDir = C0.dataDir;  C.figDir = C0.figDir;  C.outDir = C0.outDir;
if ~exist(C.figDir, 'dir'); mkdir(C.figDir); end
if ~exist('DU', 'var'); DU = []; end
if ~exist('WIN', 'var'); WIN = []; end
ap_plot_all(C, D, P, SC, RES, SUM, costTab, T4, WMrep, ABL, FT, GSA, ENS, BT, DU, WIN);
fprintf('Figures saved to %s\n', C.figDir);
