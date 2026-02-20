es_batch_init;

%% Set paths and files

model_data_folder = fullfile(pathstem,'TRF_updatedMarch2025_modelling_PE','all_model_files');
max_sensors_folder = fullfile(pathstem,'TRF_updatedMarch2025_modelling_PE','max_sensors_files');

if ~isfolder(model_data_folder); mkdir(model_data_folder); end
if ~isfolder(max_sensors_folder); mkdir(max_sensors_folder); end

conditions = {'audio', 'visualLow', 'visualHigh'};
features = {'env' 'envOnset' 'envComb' 'phPE' 'phOnset' 'wordPE' 'wordOnset' 'comb'...
    'env_sub' 'envOnset_sub' 'envComb_sub' 'phPE_sub' 'phOnset_sub' 'wordPE_sub' 'wordOnset_sub'};
num_sensors = 20; % number of top sensors (highest  model accuracies) to select

%% Loop for all participants

subject_R_all = zeros(length(included_subjects),128); % to store average r values per subject (except visual model)

for s=1:length(included_subjects) % loop through model data files

    subj = included_subjects(s);
    subject2process = SID{subj};

    %% Max sensors for each feature, per participant
    load(fullfile(model_data_folder, ['allModelData_' subject2process '.mat']));

    sensorData = struct();

    subject_R_features = zeros(length(features),128); % to store average r values per feature
    subject_R_features_null = zeros(length(features),128);
    
    % Separate models
    for f = 1:length(features)
        feature = features{f}; % get feature name
        idx = models.(feature).optimal_lambda_idx; % get index of model lambda
        sensorR = zeros(length(conditions),128); % to store r values for each condition
        for c = 1:length(conditions)
            condition = conditions{c}; % get condition name
            conditionR = squeeze(mean(models.(feature).accuracies.(condition).r,1)); % average across trials
            sensorR(c,:) = conditionR(idx,:); % select r values for corresponding lambda
            sensorData.(feature).(condition) = conditionR(idx,:); % and store
        end
        % store accuracies for feature (store visual model separately)
        subject_R_features(f,:) = mean(sensorR,1);
        % get indices of sensors
        [~,indexR] = sort(subject_R_features(f,:),'descend');
        % store top 20
        sensorData.(feature).avgMaxSensors = indexR(1:num_sensors)';
    end

    % save average across all features
    baseMask = ~endsWith(features, "_sub");  % keep base & comb
    subject_R_all(s,:) = mean(subject_R_features(baseMask,:), 1, 'omitnan');
    
    % Null models
    mask     = ~endsWith(features, "_sub");   % base + comb only
    filtered = features(mask);
    
    for f = 1:length(filtered)
        baseFeat = filtered{f};                      % e.g., 'env','phS',...,'comb'
        sensorR  = zeros(length(conditions), 128);   % condition × electrode
    
        for c = 1:length(conditions)
            cond        = conditions{c};
            null_r_mat  = models_null.(baseFeat).(cond).nullr;   % [nPerm × 128]
            sensorR(c,:)= mean(null_r_mat, 1, 'omitnan');        % average over perms
            % store per-condition null r into sensorData under "<feat>_null"
            sensorData.([baseFeat '_null']).(cond) = sensorR(c,:);
        end
    
        % subject-mean null r across conditions (per electrode)
        subject_R_features_null(f,:) = mean(sensorR, 1, 'omitnan');
    
        % pick top-N null sensors (by mean across conditions)
        [~, indexR] = sort(subject_R_features_null(f,:), 'descend');
        sensorData.([baseFeat '_null']).avgMaxSensors = indexR(1:num_sensors).';
    end
    
    % save individual sensor info
    save(fullfile(max_sensors_folder,['maxSensors_' subject2process '_new.mat']),'sensorData');

end

%% Compute max sensors for grand average
% average r across subjects
average_R = mean(subject_R_all,1); % all features
% get indices of sensors
[~,indexR_all] = sort(average_R,'descend');
% get top 20
maxSensors_grand_average = indexR_all(1:num_sensors)';
save(fullfile(max_sensors_folder,'maxSensors_grand_average.mat'),'maxSensors_grand_average', ...
    'average_R', 'subject_R_all');
