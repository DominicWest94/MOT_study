%% Set up global variables and subject definitions

es_batch_init;

% load SPM
%spm('EEG'); % better to do this manually after starting Matlab so that spm isn't loaded each time scripts are run (takes time)

%% Preprocess continuous data (prior to epoching)
% % Parallel processing?
% parpool(4);
% parfor s=1:length(fileName) % for parallel processing over subjects
for s=1:length(fileName)
    PreprocessMEGDataBeforeEpochs_1Subj(pathstem,rawpathstem,SID{s},fileName{s},blocksin{s},badeeg{s},badcomp{s},fs_new);
end
% % Shut down parallel pool
% delete(gcp('nocreate'));
%% Epoching and mTRF modelling
dw_batch_encodingV10;

%% Find best sensors
dw_maxSensorsV6;

%% Optional spectral analysis
dw_batch_EEGpower;

%% Plot average mTRF weights
dw_average_plotsV9;

%% Topo plots
dw_topos_TFCEV2;

%% ADHD
dw_prepare_ADHD_scores
