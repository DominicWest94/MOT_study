clearvars

%% Get folder names and subject list

es_batch_init;

%% Set-up variables (e.g. subject IDs and file paths)

conditions = {'audio', 'visualLow', 'visualHigh'};
% features = {'env' 'envOnset' 'envComb' 'phS' 'phOnset' 'wordS' 'wordOnset' 'comb'...
%     'env_sub' 'envOnset_sub' 'envComb_sub' 'phS_sub' 'phOnset_sub' 'wordS_sub' 'wordOnset_sub'}; DW
features = {'env' 'envOnset' 'envComb' 'phPE' 'phOnset' 'wordPE' 'wordOnset' 'comb'...
    'env_sub' 'envOnset_sub' 'envComb_sub' 'phPE_sub' 'phOnset_sub' 'wordPE_sub' 'wordOnset_sub'};

stimulus_folder  = '../stimuli_updatedMarch2025';

% fig_folder = fullfile(pathstem, 'TRF_updatedMarch2025_modelling'); - DW
fig_folder = fullfile(pathstem, 'TRF_updatedMarch2025_modelling_PE');
figures_folders = struct();
for f = features
    folder_name = [f{1}, '_encoding_figures'];
    folder_path = fullfile(fig_folder, folder_name);
    figures_folders.(f{1}) = folder_path;
    if ~isfolder(folder_path), mkdir(folder_path); end
end
model_data_folder = fullfile(fig_folder, 'all_model_files');
if ~isfolder(model_data_folder), mkdir(model_data_folder); end

% Model hyperparameters
tmin = -100;
tmax = 1000;
% lambdas = 10.^(-3:6);
% lambdas = 10.^(-8:11);
lambdas = 2.^(-28:2:30);
fs_new = 64;

%% Prepare model features for all chapters
% NSL tools parameters
loadload;
paras = [8 8 -2 0];
fs_spec = inv(paras(1)/1000);

audio_list = dir(fullfile(stimulus_folder,'audio_*.wav'));
pred_list = dir(fullfile(stimulus_folder,'audio_*GPT.mat'));

% Loop through audio files
for a=1:numel(audio_list)
    % Load audio data
    audio_file = audio_list(a).name;
    [x, fs] = audioread(fullfile(stimulus_folder,audio_file));
    x = nt_resample(x,16000,fs); % downsample to 16000 Hz (needed for nst functions)
    x = unitseq(x); % normalize to zero-mean and unit variance (needed for nst functions)  
    spec = wav2aud(x,paras); % get spectrogram
    
    % Envelope
    env = sum(spec,2); % sum over spectral channels to compute wideband envelope
    env = nt_resample(env,fs_new,fs_spec); % downsample to fs of EEG analysis

    % Envelope onsets    
    envOnset = max(diff(spec,1,1),0); % rectified derivative of spectrogram
    envOnset = [envOnset; zeros(1,size(envOnset,2))]; % add zero sample (to all frequency channels)
    envOnset = sum(envOnset,2); % sum over channels
    envOnset = nt_resample(envOnset,fs_new,fs_spec); % downsample to fs of EEG analysis
    
    % Phoneme and word predictability
    pred_file = pred_list(a).name;
    % load(fullfile(stimulus_folder,pred_file),'model'); DW
    load(fullfile(stimulus_folder,pred_file),'model','stim');  % need stim.wordOnsets & stim.segmentOnsets

    % Phoneme PE
    phPE = model.segments.peSumAbs;
    
    % Word PE (sum of segment peSumAbs within each word, written at the word onset)
    wordPE = zeros(size(model.segments.surprisal,1),1);  % same length as other predictors
    nWordsThisChapter = numel(stim.orth); 
    for i = 1:nWordsThisChapter
        % skip pauses/noise if present
        if strcmp(stim.phon{i},'<p:>') || strcmp(stim.phon{i},'<usb>'), continue; end
        segIdx = stim.segmentOnsets{i};   % sample indices of this word's segments (64 Hz)
        if isempty(segIdx), continue; end
        % sum absolute phoneme PEs for this word
        wordPE(stim.wordOnsets(i),1) = nansum(phPE(segIdx));
    end

    % phS = model.segments.surprisal; DW
    % wordS = model.words.surprisal; DW

    % Phoneme onsets
    % phOnset = phS; DW
    phOnset = phPE;
    phOnset(phOnset~=0) = 1;

    % Word onsets
    % wordOnset = wordS; DW
    wordOnset = wordPE;
    wordOnset(wordOnset~=0) = 1;

    % Normalise continuous data
    env = zscore(env,0,1); % normalise by z-scoring
    envOnset = zscore(envOnset,0,1);
    % phS = zscore(phS,0,1); DW
    % wordS = zscore(wordS,0,1); DW
    phPE = zscore(phPE,0,1);
    wordPE = zscore(wordPE,0,1);

    % Cut off final value of acoustic features to match length of phS and phE
    env = env(1:end-1,:);
    envOnset = envOnset(1:end-1,:);

    s = struct();
    
    for iF = 1:numel(features) % have changed cases to PE instead of S - DW
        f = features{iF};
        switch f
            case 'env'
                s.env = env;
            case 'envOnset'
                s.envOnset = envOnset;
            case 'envComb'
                s.envComb = [env, envOnset];
            % case 'phS' - DW
            %     s.phS = phS;
            case 'phPE'
                s.phPE = phPE;
            case 'phOnset'
                s.phOnset = phOnset;
            % case 'wordS' - DW
            %     s.wordS = wordS;
            case 'wordPE'
                s.wordPE = wordPE;
            case 'wordOnset'
                s.wordOnset= wordOnset;
            case 'comb'
                s.comb = [env,envOnset,phPE,phOnset,wordPE,wordOnset];
            case 'env_sub'
                s.env_sub = [envOnset,phPE,phOnset,wordPE,wordOnset];
            case 'envOnset_sub'
                s.envOnset_sub = [env,phPE,phOnset,wordPE,wordOnset];
            case 'envComb_sub'
                s.envComb_sub = [phPE,phOnset,wordPE,wordOnset];
            % case 'phS_sub' - DW
            %     s.phS_sub = [env,envOnset,phOnset,wordS,wordOnset];
            case 'phPE_sub'
                s.phPE_sub = [env,envOnset,phOnset,wordPE,wordOnset];
            case 'phOnset_sub'
                s.phOnset_sub = [env,envOnset,phPE,wordPE,wordOnset];
            % case 'wordS_sub'
            %     s.wordS_sub = [env,envOnset,phS,phOnset,wordOnset];
            case 'wordPE_sub'
                s.wordPE_sub = [env,envOnset,phPE,phOnset,wordOnset];
            case 'wordOnset_sub'
                s.wordOnset_sub = [env,envOnset,phPE,phOnset,wordPE];
        end
    end

    all_stim(a) = s;  % append

end
% clear env envOnset phS phOnset wordS wordOnset x model COCHBA a1map - DW
clear env envOnset phPE phOnset wordPE wordOnset x model COCHBA a1map

%% Loop over subjects and chapters

for s=1:length(included_subjects)
    tic
    subj = included_subjects(s);
    fprintf('Processing subject %d (no. %d out of %d)\n', subj, s, length(included_subjects));
    
    % Initialise a structure to hold all stim and response data
    data = struct();
    
    % Loop through conditions and features
    for c = 1:numel(conditions)
        for iF = 1:numel(features)
            % Construct the field name dynamically
            fieldName = ['stim_' conditions{c} '_' features{iF}];           
            data.(fieldName) = [];
        end
        respName = ['resp_' conditions{c}];
        data.(respName) = [];
    end
        
    for b=1:numel(blocksout{subj})
        
        subject2process = SID{subj};
        blocks2process = blocksout{subj};
        
        %% Prepare response data and stim data
        
        % Load Response Data
        filename = fullfile(pathstem,subject2process,sprintf('dicafMndspmeeg_%d.mat',str2double(blocks2process(b))));  
        D = spm_eeg_load(filename);
        resp = D(:,:); % data is a matrix of N channels x N timepoints
        
        % Get indices of EEG channels
        indChannels = D.selectchannels('EEG');
        
        % Get indices of EOG channels
        indChannelsEOG = D.selectchannels('EOG');
        
        % Reshape from N channels x N timepoints to N timepoints x N channels
        resp = permute(resp,[2 1]);
        
        % Resample if necessary
        if D.fsample~=fs_new
            resp = nt_resample(resp,fs_new,D.fsample);
        end
        
        % Get times of events
        events = D.events;
        indTriggers = find(ismember({events(:).type},'STATUS'));
        triggerVals = [events(indTriggers).value];
        triggerTimes = [events(indTriggers).time];
        
        % Extract stim info from triggers
        chapter = (triggerVals(3)-125)/10; % equation to convert trigger value to chapter number
        current_stim = all_stim(chapter); % select stim data for current chapter

        if triggerVals(2) == 95
            condition = 'audio';
        else
            condition = 'visual';
        end
        if triggerVals(4) == 125
            MOT_load = 'Low';
        else
            MOT_load = 'High';
        end

        % Triggers in seconds
        speechOnset = triggerTimes(triggerVals==195);
        MOTOnset = triggerTimes(triggerVals==235);
        MOTOffset = triggerTimes(triggerVals==245);

        % Convert to samples
        speechOnset = round(speechOnset*fs_new);
        MOTOnset = round(MOTOnset*fs_new);
        MOTOffset = round(MOTOffset*fs_new);

        % Select only EEG electrodes
        resp = resp(:,indChannels);
        
        % Normalise data
        resp = zscore(resp,0,1);
        
        % Pad stim data with zeros at start to align with EEG trigger values
        % (due to gap between EEG start and speech onset)
        flds = fieldnames(current_stim);
        for iF = 1:numel(flds)
            f = flds{iF};
            current_stim.(f) = [ ...
                zeros(speechOnset-1, size(current_stim.(f),2)); ...
                current_stim.(f)];
        end
        
        %% Epoch data
        % initialise empty cell arrays – one per feature
        for iF = 1:numel(features)
            stim_epoch.(features{iF}) = {};
        end

        resp_epoch = {};
        bad_epoch = [];
    
        epochDur = 10; % in seconds
        epochDur = floor(epochDur*fs_new); % convert to samples
        
        % Epoch trials here
        for e=1:length(MOTOnset)
            resp_epoch = [resp_epoch; resp(MOTOnset(e):MOTOnset(e)+epochDur-1,:)];
            for k = 1:numel(features)
                f   = features{k};
                seg = current_stim.(f)(MOTOnset(e):MOTOnset(e)+epochDur-1,:);
                stim_epoch.(f){end+1,1} = seg;
            end
            % Artefact detection for current trial
            thresh = 2;
            prop = .1;
            summary = mean(abs(resp(MOTOnset(e):MOTOnset(e)+epochDur-1,:)),2); % take absolute and then mean across channels

            bad_samples = summary>thresh; % threshold data
            if (numel(find(bad_samples))/numel(bad_samples))>prop % if number of thresholded datapoints exceed specified proportion, will mark as bad
                bad_epoch = [bad_epoch; 1];
            else
                bad_epoch = [bad_epoch; 0];
            end 
        end
        
        % How many epochs before artefact rejection
        nEpochsAll = size(resp_epoch,1);

        % Artefact rejection
        if nEpochsAll > 10
            ind_good = find(~bad_epoch);           
            for iF = 1:numel(features)
                stim_epoch.(features{iF}) = stim_epoch.(features{iF})(ind_good);
            end
            resp_epoch = resp_epoch(ind_good);
        end

        % How many epochs after artefact rejection
        nEpochsGood = size(resp_epoch,1);
        fprintf('\nRejecting %d out of %d trials\n\n',nEpochsAll-nEpochsGood,nEpochsAll);
        
        % Gather all epochs by condition, across blocks
        % Prepare field names
        if strcmp(condition,'visual')
            conditionName = [condition MOT_load];
        else
            conditionName = condition;
        end
        respName = ['resp_' conditionName];       
        % Store epochs for block in 'data' structure
        for iF = 1:numel(features)
            fieldName = ['stim_' conditionName '_' features{iF}];
            data.(fieldName) = [data.(fieldName); stim_epoch.(features{iF})];
        end
        data.(respName) = [data.(respName); resp_epoch];

    end
        
    %% Compute model for each condition
    % Run cross-validation for each condition (rather than per block, to
    % prevent over-fitting)
    
    responses = strcat('resp_', conditions);
    
    cv = struct();

    for f = 1:numel(features)
        feat = features{f};
        disp(['Crossval: ' feat]);
        for c = 1:numel(conditions)
            cond = conditions{c};
            stim_field = sprintf('stim_%s_%s', cond, feat);
            resp_field = responses{c};
            cv.(cond).(feat) = mTRFcrossval( ...
                data.(stim_field), data.(resp_field), fs_new, 1, tmin, tmax, lambdas, ...
                'zeropad', 0 );
        end
    end
    
    % Truncate crossval datasets to smallest trial size
    cv_avg = struct();

    for f = 1:numel(features)
        feat = features{f};

        % Extract 'r' from each condition dynamically
        r_data = cell(1, numel(conditions));
        for c = 1:numel(conditions)
            cond = conditions{c};
            r_data{c} = cv.(cond).(feat).r;
        end

        % Perform truncation and averaging
        cv_avg.(feat) = dw_truncate_and_mean(r_data{:});
    end
   
    % Find optimal lambda
    optimal = struct();

    for f = 1:numel(features)
        feat = features{f};
        disp(['Finding optimal lambda: ' feat]);

        % Compute mean across folds (dim=3) and channels (dim=1)
        avg_r = squeeze(mean(mean(cv_avg.(feat),3),1));

        % Find the max correlation and its corresponding index
        [optimal.(feat).rmax, optimal.(feat).idx] = max(avg_r);

        % Optimal lambda for the current feature
        optimal.(feat).lambda = lambdas(optimal.(feat).idx);
    end

    % Train models
    models = struct();

    model_count = 0;
    for c = 1:numel(conditions)
        cond = conditions{c};
        resp_field = ['resp_' cond];

        for f = 1:numel(features)
            feat = features{f};
            model_count = model_count + 1;

            disp(['Training: ' cond ' ' feat ' (model ' num2str(model_count) ' out of ' num2str(numel(conditions)*numel(features)) ')']);

            stim_field = sprintf('stim_%s_%s', cond, feat);
            lambda     = optimal.(feat).lambda;

            models.(cond).(feat) = mTRFtrain(...
                data.(stim_field), data.(resp_field), fs_new, 1, tmin, tmax, lambda, 'zeropad', 0);
        end
    end
    
    %% Permutation statistics

    perm_null = struct();

    for f = 1:numel(features)
        feat = features{f};
        disp(['Permutation: ' feat]);
        lambda = optimal.(feat).lambda;

        for c = 1:numel(conditions)
            cond = conditions{c};
            stim_field = sprintf('stim_%s_%s', cond, feat);
            resp_field = ['resp_' cond];

            perm_null.(cond).(feat) = mTRFpermute(...
                data.(stim_field), data.(resp_field), fs_new, 1, 'permute', tmin, tmax, lambda);
        end
    end
    
    %% Plots
    % Model accuracies
     for f = 1:numel(features)
        feat = features{f};
        fig_num = 1000*f;

        data2plot = mean(cv_avg.(feat), 3);
        figure(fig_num);
        boxplot(data2plot, 'Labels', lambdas);
        ylabel('Correlation');
        xlabel('Lambda');
        title(['Model accuracy (' feat ') across all conditions']);
        grid on;
        saveas(fig_num, fullfile(figures_folders.(feat), [feat '_modelAccuracy_' subject2process '_all.png']));

        for c = 1:numel(conditions)
            cond = conditions{c};
            fig_num_cond = fig_num + c*100;
            data2plot_cond = mean(cv.(cond).(feat).r, 3);

            figure(fig_num_cond);
            boxplot(data2plot_cond, 'Labels', lambdas);
            ylabel('Correlation');
            xlabel('Lambda');
            title(['Model accuracy (' feat ') for ' cond ' condition']);
            grid on;
            saveas(fig_num_cond, fullfile(figures_folders.(feat), [feat '_modelAccuracy_' subject2process '_' cond '.png']));

            % Model weights plot
            fig_num_weights = fig_num_cond + 50;
            weights = models.(cond).(feat).w;
            figure(fig_num_weights);
            if size(weights,1) > 1
                data_weights = squeeze(rms(weights,1));
                plot_title = ['RMS of Model weights (' feat ') for ' cond];
            else
                data_weights = squeeze(mean(weights,1));
                plot_title = ['Model weights (' feat ') for ' cond];
            end
            plot(models.(cond).(feat).t, data_weights);
            xlabel('Lag (ms)');
            title(plot_title);
            saveas(fig_num_weights, fullfile(figures_folders.(feat), [feat '_modelWeights_' subject2process '_' cond '.png']));
        end
    end
    
    toc
    %% Save data
    % Combine model accuracies, weights, and optimal lambdas
    final_models = struct();

    for f = 1:numel(features)
        feat = features{f};

        final_models.(feat).accuracies = struct();
        final_models.(feat).weights = struct();

        % Optimal values
        final_models.(feat).optimal_lambda = optimal.(feat).lambda;
        final_models.(feat).optimal_lambda_idx = optimal.(feat).idx;
        final_models.(feat).optimal_rmax = optimal.(feat).rmax;

        % Loop through conditions
        for c = 1:numel(conditions)
            cond = conditions{c};

            % Model accuracies from cross-validation
            final_models.(feat).accuracies.(cond) = cv.(cond).(feat);

            % Model weights from training
            final_models.(feat).weights.(cond) = models.(cond).(feat);
        end
    end

    final_models.lambdas = lambdas;

    % Store null model accuracies
    final_models_null = struct();
    mask = ~endsWith(features, "_sub");
    filtered_features = features(mask);

    for f = 1:numel(filtered_features)
        feat = filtered_features{f};
        final_models_null.(feat) = struct();

        for c = 1:numel(conditions)
            cond = conditions{c};
            final_models_null.(feat).(cond) = perm_null.(cond).(feat);
        end
    end

    % Rename structure
    models = final_models;
    models_null = final_models_null;
    
    % Save combined structures
    save(fullfile(model_data_folder, ['allModelData_' subject2process '.mat']), ...
         'models', 'models_null');
 
    % close figures
    figHandles = findall(0, 'Type', 'figure');
    close(figHandles([figHandles.Number] >= 1000 & [figHandles.Number] <= 16000));
    
    clear cv cv_avg optimal models* perm_null stim_epoch resp_epoch resp data

end
