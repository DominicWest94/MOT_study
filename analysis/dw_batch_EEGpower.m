clearvars

%% Get folder names and subject list

es_batch_init;

%% Set-up variables (e.g. subject IDs and file paths)

conditions = {'audio', 'visualLow', 'visualHigh'};

stimulus_folder  = '../stimuli';
figures_folder_EEGpower = fullfile(pathstem,'spectral_data','figures');
spectral_data_folder = fullfile(pathstem,'spectral_data','data');

if ~isfolder(figures_folder_EEGpower); mkdir(figures_folder_EEGpower); end
if ~isfolder(spectral_data_folder); mkdir(spectral_data_folder); end

%% Loop over subjects and blocks

% Preallocate group-level container
data_groupSpectra = struct();
for c = 1:length(conditions)
    data_groupSpectra.(conditions{c}) = {}; % each will hold one cell per subject
end

for s=1:length(included_subjects)
    subj = included_subjects(s);
    fprintf('Processing subject %d (no. %d out of %d)\n', subj, s, length(included_subjects));
    
    % Initialise a structure to hold all data
    data = struct();
    
    % Loop through conditions and features
    for i = 1:length(conditions)
        fieldName_resp = ['all_' conditions{i} '_resp'];
        fieldName_spectra = ['mean_' conditions{i} '_spectra'];
        data.(fieldName_resp) = [];
        data.(fieldName_spectra) = [];
    end
        
    for b=1:numel(blocksout{subj})
        
        subject2process = SID{subj};
        blocks2process = blocksout{subj};
        
        %% Prepare response data
        
        % Load Response Data - use EEG files before final resampling, to get 256Hz instead of 64Hz
        filename = fullfile(pathstem,subject2process,sprintf('icafMndspmeeg_%d.mat',str2double(blocks2process(b))));  
        D = spm_eeg_load(filename);
        resp = D(:,:); % data is a matrix of N channels x N timepoints
        
        % Get indices of EEG channels
        indChannels = D.selectchannels('EEG');
        
        % Get indices of EOG channels
        indChannelsEOG = D.selectchannels('EOG');
        
        % Reshape from N channels x N timepoints to N timepoints x N channels
        resp = permute(resp,[2 1]);
        
        % Get sample rate
        fs_new = D.fsample;
        
        % Get times of events
        events = D.events;
        indTriggers = find(ismember({events(:).type},'STATUS'));
        triggerVals = [events(indTriggers).value];
        triggerTimes = [events(indTriggers).time];
        
        % Extract stim info from triggers
        chapter = (triggerVals(3)-125)/10; % equation to convert trigger value to chapter number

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
        
        %% Epoch data
        resp_epoch = {};
        bad_epoch = [];
    
        epochDur = 10; % in seconds
        epochDur = floor(epochDur*fs_new); % convert to samples
        
        % Epoch trials here
        for e=1:length(MOTOnset)
            resp_epoch = [resp_epoch; resp(MOTOnset(e):MOTOnset(e)+epochDur-1,:)];           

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
            resp_epoch = resp_epoch(ind_good);
        end

        % How many epochs after artefact rejection
        nEpochsGood = size(resp_epoch,1);
        fprintf('\nRejecting %d out of %d trials\n\n',nEpochsAll-nEpochsGood,nEpochsAll);
        
        % Gather all epochs by condition, across blocks
        if strcmp(condition,'audio')
            data.all_audio_resp = [data.all_audio_resp; resp_epoch];
        elseif strcmp(condition,'visual')
            fieldName = ['all_visual' MOT_load '_resp'];
            data.(fieldName) = [data.(fieldName); resp_epoch];
        end

    end
    
    %% Get neural power across conditions, per participant
    
    % Set frequency limits and scale
    powerMax = -inf;
    f_low = 8;
    f_high = 12;

    % Loop through trials in each condition
    for c = 1:length(conditions)
        fieldName_resp = ['all_' conditions{c} '_resp']; % get condition/field name
        fieldName_spectra = ['mean_' conditions{c} '_spectra'];

        F_cond = {};
        for i = 1:length(data.(fieldName_resp)) % loop through trials
            [F, xf] = spectra(data.(fieldName_resp){i}, fs_new);
            F_cond{i,1} = abs(F).^2; % get power (squared magnitude)
        end

        Y = cat(3, F_cond{:});
        meanSpectra = mean(Y, 3); % get mean across trials
        data.(fieldName_spectra) = meanSpectra; % and save in data structure
        data_groupSpectra.(conditions{c}){end+1} = meanSpectra; % and also save in group container        

        % Get frequency range indices from 'xf' (output from 'spectra')
        f_idx = find(xf >= f_low & xf <= f_high);

        % Update global power range, finding overall max across conditions
        powerMax = max(powerMax, max(meanSpectra(f_idx, :), [], 'all'));
    end

    % Create combined plot
    figure('Position', [200, 200, 1200, 600]);
    tiledlayout(1, length(conditions), 'TileSpacing', 'compact');
    
    for c = 1:length(conditions)
        nexttile;
    
        meanSpectra = data.(['mean_' conditions{c} '_spectra']);
        f_idx = find(xf >= f_low & xf <= f_high);
        frequencies = xf(f_idx);
    
        imagesc(frequencies, 1:size(meanSpectra, 2), meanSpectra(f_idx, :)');
        axis xy;
        xlabel('Frequency (Hz)');
        if c == 1, ylabel('Channel'); end % only add y-axis label to first subplot
        title(conditions{c});
        caxis([0 powerMax]);
        if c == length(conditions)
            col = colorbar;
            col.Label.String = 'Power (\muV^2)';
        end
    end
    
    sgtitle(['Mean Power Spectrum Across Conditions, Subject ' num2str(subj)]);
    
    % Save only spectral data (to reduce file size)
    spectral_data = struct();
    for c = 1:length(conditions)
        fieldName_spectra = ['mean_' conditions{c} '_spectra']; % get condition/field name
        spectral_data.(fieldName_spectra) = data.(fieldName_spectra);
    end

    figure_saveName = sprintf('neuralPower_%dto%d_%s.png',f_low,f_high,subject2process);
    data_saveName = sprintf('neuralPower_%dto%d_%s.mat',f_low,f_high,subject2process);
    saveas(gcf,fullfile(figures_folder_EEGpower,figure_saveName)); close(gcf);
    save(fullfile(spectral_data_folder,data_saveName), 'spectral_data');
end

%% Get grand average neural power, per condition

% Set frequency limits and scale
powerMax = -inf;

data_grandMeanSpectra = struct();
for c = 1:length(conditions)
    all_subject_data = cat(3, data_groupSpectra.(conditions{c}){:});
    groupSpectra = mean(all_subject_data, 3);
    data_grandMeanSpectra.(conditions{c}) = groupSpectra;

    powerMax = max(powerMax, max(groupSpectra(f_idx, :), [], 'all'));
end

% Plot
figure('Position', [200, 200, 1200, 400]);
tiledlayout(1, length(conditions), 'TileSpacing', 'compact');

for c = 1:length(conditions)
    nexttile;
    
    groupSpectra = data_grandMeanSpectra.(conditions{c});
    imagesc(frequencies, 1:size(groupSpectra, 2), groupSpectra(f_idx, :)');
    axis xy;
    xlabel('Frequency (Hz)');
    if c == 1, ylabel('Channel'); end
    title(conditions{c});
    caxis([0 powerMax]);
    if c == length(conditions)
        col = colorbar;
        col.Label.String = 'Power (\muV^2)';
    end
end
sgtitle('Group-Averaged EEG Power Spectrum Across Conditions');

% Save
figure_saveName = sprintf('grandMean_neuralPower_%dto%d.png',f_low,f_high);
data_saveName = sprintf('grandMean_neuralPower_%dto%d.mat',f_low,f_high);
saveas(gcf,fullfile(figures_folder_EEGpower,figure_saveName));
save(fullfile(spectral_data_folder,data_saveName), 'data_grandMeanSpectra');
