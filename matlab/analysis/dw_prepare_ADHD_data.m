% -------------------------------------------------------------------------
% Merge Exp1 TRF accuracy (phS) with BAARS-IV Inattentive scores
% Output: CSVs ready for R (wide + long)
% Dominic West / Feb 2026
% -------------------------------------------------------------------------

clearvars; close all;

%% 0) Initialise paths / subject definitions
es_batch_init;  % defines: pathstem, SID, included_subjects, etc.

% ---------------- USER SETTINGS ----------------
% ADHD Qualtrics export (your cleaned CSV)
behavioural_folder = fullfile('..','behavioural_files');
adhd_fname = fullfile(behavioural_folder,'ADHD_questionnaire.csv');

% TRF root (where all_model_files and max_sensors_files live)
TRF_root          = fullfile(pathstem,'TRF_updatedMarch2025_modelling');
model_data_folder = fullfile(TRF_root,'all_model_files');
max_sensors_folder= fullfile(TRF_root,'max_sensors_files');

% Output folder for R-friendly CSVs
out_folder = fullfile(TRF_root,'r_data');
if ~isfolder(out_folder), mkdir(out_folder); end

% What you're analysing
model_name = 'phS';
conds = {'audio','visualLow','visualHigh'};

% ROI electrodes (label-based)
cluster1 = {'B29' 'B30' 'B28' 'C5' 'C4' 'C3' 'C6' 'B27' 'B31' 'D12' 'B32' ...
            'C2' 'C11' 'D2' 'C23' 'D13' 'C10' 'C12' 'C24' 'D4' 'D3' 'D1'}';
% ------------------------------------------------

%% 1) Load ADHD data
Tadhd = readtable(adhd_fname);

% Your key columns (as per your earlier script)
Inatt = Tadhd.SC2;           % Inattentive (0–27)
zInatt = zscore(Inatt);

% Subject numbers in Qualtrics (Q4): e.g. 15 corresponds to subj15
subjNum_adhd = Tadhd.Q4;

% Make canonical subject IDs matching SID format: subj01, subj15, ...
subjID_adhd = arrayfun(@(x) sprintf('subj%02d', x), subjNum_adhd, 'UniformOutput', false);

% ADHD table for joining
ADHD = table(subjID_adhd(:), subjNum_adhd(:), Inatt(:), zInatt(:), ...
    'VariableNames', {'subjID','subjNum','Inatt','zInatt'});

%% 2) ROI indices (using the same BioSemi layout convention you use elsewhere)
% Use your Biosemi128_layout.mat if available; otherwise fall back to FT labels.
roi_idx = [];
labels = [];

if exist('Biosemi128_layout.mat','file')
    S = load('Biosemi128_layout.mat','layout');
    labels = S.layout.label(1:128);
else
    % fallback: FieldTrip layout if you prefer
    cfg = []; cfg.layout = 'biosemi128.lay';
    layout = ft_prepare_layout(cfg);
    labels = layout.label(1:128);
end

[~,roi_idx] = intersect(labels, cluster1, 'stable');
if isempty(roi_idx)
    error('ROI indices are empty. Check electrode labels / layout.');
end

%% 3) Loop through subjects: compute ROI-mean accuracies + nTrials
subj_incl = included_subjects(:);                         % numeric indices used in es_batch_init
sid_incl  = SID(subj_incl);                               % cellstr like {'subj01',...}

nS = numel(sid_incl);

r_audio = nan(nS,1);
r_low   = nan(nS,1);
r_high  = nan(nS,1);

ntr_audio = nan(nS,1);
ntr_low   = nan(nS,1);
ntr_high  = nan(nS,1);

for i = 1:nS
    sid = sid_incl{i};  % e.g., 'subj15'

    f_models = fullfile(model_data_folder, ['allModelData_' sid '.mat']);
    f_sens   = fullfile(max_sensors_folder, ['maxSensors_' sid '_new.mat']);

    if ~exist(f_models,'file') || ~exist(f_sens,'file')
        warning('Missing files for %s. Skipping.', sid);
        continue;
    end

    load(f_models, 'models');        % contains models.(feat).accuracies.(cond).r
    load(f_sens,   'sensorData');    % contains sensorData.(feat).(cond) = 1×128

    % --- ROI-mean accuracies (phS) ---
    r_audio(i) = mean(sensorData.(model_name).audio(roi_idx), 'omitnan');
    r_low(i)   = mean(sensorData.(model_name).visualLow(roi_idx), 'omitnan');
    r_high(i)  = mean(sensorData.(model_name).visualHigh(roi_idx), 'omitnan');

    % --- trial counts (folds = trials) ---
    % mTRF stores r with dims [nLambda × nChan × nFolds] in your pipeline
    % so nTrials = size(...,3)
    ntr_audio(i) = size(models.(model_name).accuracies.audio.r, 1);
    ntr_low(i)   = size(models.(model_name).accuracies.visualLow.r, 1);
    ntr_high(i)  = size(models.(model_name).accuracies.visualHigh.r, 1);
end

EEG = table( sid_incl(:), subj_incl(:), r_audio, r_low, r_high, ntr_audio, ntr_low, ntr_high, ...
    'VariableNames', {'subjID','subjNum','Audio','Low','High','nTrials_Audio','nTrials_Low','nTrials_High'});

% Keep only subjects who actually have ADHD data
M = innerjoin(EEG, ADHD, 'Keys', 'subjID');

%% 4) Derived variables (your planned contrasts)
M.VisualMean   = mean([M.Low M.High], 2, 'omitnan');
M.TaskContrast = M.Audio - M.VisualMean;   % Audio vs Visual (mean)
M.LoadContrast = M.Low   - M.High;         % Low vs High

% Optional: trial-count summaries for visual
M.nTrials_VisualMean = mean([M.nTrials_Low M.nTrials_High], 2, 'omitnan');

%% 5) Export (wide + long)
wide_out = M(:, {'subjID','subjNum','Inatt','zInatt', ...
                 'Audio','Low','High','VisualMean','TaskContrast','LoadContrast', ...
                 'nTrials_Audio','nTrials_Low','nTrials_High','nTrials_VisualMean'});

writetable(wide_out, fullfile(out_folder, 'EEGxADHD_phS_ROI_WIDE.csv'));

% Long format for mixed models
subjID = wide_out.subjID;
subjNum= wide_out.subjNum;
Inatt  = wide_out.Inatt;
zInatt = wide_out.zInatt;

long_out = table();
long_out.subjID  = repmat(subjID,  3,1);
long_out.subjNum = repmat(subjNum, 3,1);
long_out.Inatt   = repmat(Inatt,   3,1);
long_out.zInatt  = repmat(zInatt,  3,1);

long_out.Condition = [repmat("Audio", numel(subjID),1);
                      repmat("Low",   numel(subjID),1);
                      repmat("High",  numel(subjID),1)];

long_out.Accuracy = [wide_out.Audio; wide_out.Low; wide_out.High];

long_out.nTrials  = [wide_out.nTrials_Audio;
                     wide_out.nTrials_Low;
                     wide_out.nTrials_High];

writetable(long_out, fullfile(out_folder, 'EEGxADHD_phS_ROI_LONG.csv'));

disp('Saved:');
disp(fullfile(out_folder, 'EEGxADHD_phS_ROI_WIDE.csv'));
disp(fullfile(out_folder, 'EEGxADHD_phS_ROI_LONG.csv'));

%% 6) Quick sanity-check plots
figure('Color','w','Name','EEG x ADHD sanity checks');

subplot(2,2,1)
histogram(wide_out.Inatt);
xlabel('BAARS Inattentive'); ylabel('Count'); title('Inattentive distribution');

subplot(2,2,2)
scatter(wide_out.Inatt, wide_out.TaskContrast, 'filled');
lsline; grid on
xlabel('BAARS Inattentive'); ylabel('Audio - VisualMean');
title(sprintf('Task contrast vs Inatt (r=%.2f)', corr(wide_out.Inatt, wide_out.TaskContrast, 'Rows','complete')));

subplot(2,2,3)
scatter(wide_out.Inatt, wide_out.LoadContrast, 'filled');
lsline; grid on
xlabel('BAARS Inattentive'); ylabel('Low - High');
title(sprintf('Load contrast vs Inatt (r=%.2f)', corr(wide_out.Inatt, wide_out.LoadContrast, 'Rows','complete')));

subplot(2,2,4)
boxplot([wide_out.Audio wide_out.Low wide_out.High], 'Labels', {'Audio','Low','High'});
ylabel('ROI mean accuracy (r)'); title('phS ROI accuracy by condition');
grid on