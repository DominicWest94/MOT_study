%% Plot average TRFs

% Dominic West/September 2025

% Loads TRF model accuracies and model weights, and creates figures for
% model weights. Model accuracies are only loaded to be saved as csv files.
% Only the first three sections are necessary to run. Each subsequent 
% section can be run independently, as needed.

% REQUIRED PARAMETERS
% User can specify if the weights used are extracted from a model trained
% on all speech features or are extracted from separately trained models.
% User can also specify if the electrodes/sensors used in the analysis are
% selected from the top 20 with highest model accuracy from a grand average
% model across all participants, models, and conditions ('grand'), from the
% top 20 sensors per participant and model ('separate'), or from a manual
% selection of sensors ('specify'). If 'specify' is chosen, then the user
% can choose to either define a grouping/cluster of electrodes, or choose
% 'all' to compute using all electrodes.

%% Set paths and parameters
es_batch_init;
% Clean path and prioritise FT SPM12 MEX
restoredefaultpath
addpath('/Volumes/cisc1/projects/sohoglu_moteeg1/exp1/scripts_eeg/ft_shims', '-begin');  % <-- shim first
addpath('/Volumes/cisc1/projects/sohoglu_moteeg1/exp1/scripts_eeg/fieldtrip'); ft_defaults
% Ensure SPM12 (with mex) is early; demote old SPMs if present
ftroot = fileparts(which('ft_defaults'));
addpath(fullfile(ftroot,'external','spm12'), '-begin')
p8 = fullfile(ftroot,'external','spm8');
p2 = fullfile(ftroot,'external','spm2');
if exist(p8,'dir'), rmpath(p8); end
if exist(p2,'dir'), rmpath(p2); end
rehash toolboxcache
% Sanity check: this should show the shim first
which spm_bwlabel -all

% --------- folders ----------
TRF_root          = fullfile(pathstem,'TRF_updatedMarch2025_modelling');
model_data_folder = fullfile(TRF_root,'all_model_files');
max_sensors_folder= fullfile(TRF_root,'max_sensors_files');
weights_folder    = fullfile(TRF_root,'weights_TFCE');
d_prime_folder    = fullfile(TRF_root,'d_primes');
r_folder          = fullfile(TRF_root,'r_data');

% --------- experimental dimensions ----------
conditions = {'audio','visualLow','visualHigh'};
features   = {'env','envOnset','envComb','phS','phOnset','wordS','wordOnset','comb'};

model_names    = {'Broadband Envelope','Envelope Onset','Combined Env+On', ...
                  'Phoneme Surprisal','Phoneme Onset','Word Surprisal','Word Onset','Combined Model'};
condition_names = {'Audio','Low Load','High Load'};

extract_from_full = true;      % extract weights from combined model

% --------- set file name variable -----------
if extract_from_full
    saveName_weights = '_FromComb';
else
    saveName_weights = '_FromSeparate';
end

% --------- sensor selection for TRF plots ----------
sensor_selection = 'specify';  % 'grand' | 'separate' | 'specify'
whichCluster     = 'mid+rear';      % 'mid'  | 'rear'     | 'all'

% define clusters once
midCluster  = {'B29' 'B30' 'B28' 'C5' 'C4' 'C3' 'C6' 'B27' 'B31' 'D12' 'B32' 
               'C2' 'C11' 'D2' 'C23' 'D13' 'C10' 'C12' 'C24' 'D4' 'D3' 'D1'}';
rearCluster = {'D32' 'D31' 'A12' 'A15' 'A13' 'A11' 'A10' 'A14' 'A23' 'B9' ...
               'A16' 'A25' 'A24' 'D30' 'A26' 'A27' 'A28' 'A22' 'A9' 'A29'}';

% --------- FieldTrip layout ----------
load('Biosemi128_layout.mat','layout');
[~,idx_mid ] = intersect(layout.label, midCluster ,'stable');
[~,idx_rear] = intersect(layout.label, rearCluster,'stable');

switch lower(whichCluster)
    case 'mid'
        cluster_sensors = midCluster;
        cluster_name    = 'midClusterSensors';
    case 'rear'
        cluster_sensors = rearCluster;
        cluster_name    = 'rearClusterSensors';
    case 'mid+rear'
        % Force both lists to column cell arrays, then union (keep order)
        cluster_sensors = unique([midCluster(:); rearCluster(:)], 'stable');
        cluster_name    = 'mid+RearClusterSensors';
    case 'all'
        cluster_sensors = layout.label(1:128);
        cluster_name    = 'allSensors';
    otherwise
        error('Unknown whichCluster choice');
end
[~,sensor_idx] = intersect(layout.label, cluster_sensors,'stable');

%% Initialise containers
subj            = included_subjects;
numParticipants = numel(subj);
numFeatures     = numel(features);
numConds        = numel(conditions);
numElec         = 128;
numPerms        = 100;

% will get nLags after loading first file
all_accuracies      = nan(numParticipants,numFeatures,numConds,numElec);
all_accuracies_null = nan(numParticipants,numFeatures,numConds,numPerms,numElec);

% create empty struct fields (weights pre-allocated once we know nLag)
weights      = struct();   % to fill later
accuracies   = struct();   % [subjects × cond]
accuracies_null = struct();
accuracies_sub = struct();
for f = 1:numFeatures
    accuracies.(features{f})      = nan(numParticipants,numConds);
    accuracies_null.(features{f}) = nan(numParticipants,numConds);
end

for f = 1:numFeatures-1
    accuracies_sub.(features{f}) = nan(numParticipants,numConds);
end

%% Load all TRF data

if strcmpi(sensor_selection,'grand')
    S = load(fullfile(max_sensors_folder,'maxSensors_grand_average.mat'),'maxSensors_grand_average');
    maxSensors_grand_average = S.maxSensors_grand_average;
end

% ---------- per-subject load ----------
for s = 1:numParticipants
    sid = SID{subj(s)};
    load(fullfile(model_data_folder, ['allModelData_' sid '.mat']),'models','models_null');
    load(fullfile(max_sensors_folder, ['maxSensors_' sid '_new.mat']),'sensorData');

    % nLags known only after first load
    if s == 1
        timeLags = models.env.weights.audio.t; % save for later plotting
    end

    % ---------- per-feature loop ----------
    for f = 1:numFeatures
        feat      = features{f};
        feat_null = [feat '_null'];
        feat_sub  = [feat '_sub'];

        % ---- choose sensors ONCE per subject -------------------------
        switch lower(sensor_selection)
            case 'grand'
                maxSensors = maxSensors_grand_average;
            case 'separate'
                maxSensors = sensorData.(feat).avgMaxSensors;
            case 'specify'
                maxSensors = sensor_idx;
        end

        % ---- allocate weights.(feat) the very first time, using real sizes ---
        if s == 1 && ~isfield(weights, feat)
            w_sample = models.(feat).weights.(conditions{1}).w(:,:,maxSensors);
            [nW, nL, nSel] = size(w_sample);               % predictors × lags × sensors
            weights.(feat) = nan(nW, nL, nSel, numParticipants, numConds);
        end

        % ---- loop over conditions ------------------------------------
        for c = 1:numConds
            cond = conditions{c};

            % real & null accuracies
            R_real = sensorData.(feat).(cond)(:,maxSensors);
            R_null = sensorData.(feat_null).(cond)(:,maxSensors);

            % independent contribution (full model – reduced model)
            if f < numFeatures            % 'comb' itself has no sub-model
                R_full = sensorData.comb.(cond)(:,maxSensors);        % full
                R_red  = sensorData.(feat_sub).(cond)(:,maxSensors);  % –feat
                accuracies_sub.(feat)(s,c) = mean(R_full - R_red,'all');       % Δr
            end

            accuracies.(feat)(s,c)      = mean(R_real,'all');
            accuracies_null.(feat)(s,c) = mean(R_null,'all');

            all_accuracies(s,f,c,:)        = sensorData.(feat).(cond);
            all_accuracies_null(s,f,c,:,:) = models_null.(feat).(cond).nullr;  % [perm × 128]

            % store weights  (nW × nL × nSel)
            weights.(feat)(:,:, :, s, c) = models.(feat).weights.(cond).w(:,:,maxSensors);
        end
    end
end

% Extract weights from the combined model
% -----------------------------------------------------------------------
% When `extract_from_full` is TRUE, we overwrite the feature-specific
% weight matrices with the corresponding slices taken from `weights.comb`.
% The first dimension of `weights.comb` indexes the individual predictors
% in the order they were concatenated when the combined model was trained.
% -----------------------------------------------------------------------

if extract_from_full
    wC = weights.comb;   % shorthand: [nW × nL × nSel × subjects × cond]

    weights.env       = wC(1,:,:,:,:);
    weights.envOnset  = wC(2,:,:,:,:);
    weights.envComb   = wC(1:2,:,:,:,:);

    weights.phS       = wC(3,:,:,:,:);
    weights.phOnset   = wC(4,:,:,:,:);

    weights.wordS     = wC(5,:,:,:,:);
    weights.wordOnset = wC(6,:,:,:,:);

    % (weights.comb itself is left untouched)
end

clear models* sensorData

%% Export accuracies & null means to CSV
tableNames = {'audio','visualLow','visualHigh'};
featList   = fieldnames(accuracies);

for f = 1:numel(featList)
    feat = featList{f};

    % ----- real -----
    T = array2table( accuracies.(feat) , 'VariableNames',tableNames );
    T.Subject_ID = subj'; T = movevars(T,'Subject_ID','Before',1);

    fileSuffix = choose_suffix(sensor_selection,cluster_name);   % helper (see below)
    writetable( T, fullfile(r_folder, ['R_' feat fileSuffix '.csv']) );

    % ----- null -----
    Tnull = array2table( accuracies_null.(feat) , 'VariableNames',tableNames );
    Tnull.Subject_ID = subj'; Tnull = movevars(Tnull,'Subject_ID','Before',1);
    writetable( Tnull, fullfile(r_folder, ['R_' feat '_null' fileSuffix '.csv']) );
end

% ----- independent contributions ----------------------------------------
featListInd = fieldnames(accuracies_sub);
for f = 1:numel(featListInd)
    feat = featListInd{f};
    Tind = array2table( accuracies_sub.(feat) , 'VariableNames',tableNames );
    Tind.Subject_ID = subj';  Tind = movevars(Tind,'Subject_ID','Before',1);

    fileSuffix = choose_suffix(sensor_selection,cluster_name);
    writetable( Tind, fullfile(r_folder, ['R_ind_' feat fileSuffix '.csv']) );
end

% helper -------------------------------------------------------------
function suf = choose_suffix(sel,clust)
    switch lower(sel)
        case 'grand',    suf = '_averageSensors';
        case 'separate', suf = '_modelSensors';
        case 'specify',  suf = ['_' clust];
    end
end

%% D-prime sets: all-electrodes, mid-cluster, rear-cluster
% -----------------------------------------------------------------------
mu_null = squeeze(mean(all_accuracies_null,4));
sd_null = squeeze(std(all_accuracies_null,0,4)); sd_null(sd_null<eps)=eps;
dprime_ele = (all_accuracies - mu_null) ./ sd_null;           % S×M×C×128

dprime_all  = mean(dprime_ele,4);
dprime_mid  = mean(dprime_ele(:,:,:,idx_mid ),4);
dprime_rear = mean(dprime_ele(:,:,:,idx_rear),4);

save(fullfile(d_prime_folder,'dprime_sets.mat'), ...
     'dprime_all','dprime_mid','dprime_rear','subj','features','conditions');

w_all  = normalise_w(max(dprime_all ,0));
w_mid  = normalise_w(max(dprime_mid ,0));
w_rear = normalise_w(max(dprime_rear,0));

switch lower(whichCluster)
    case 'mid',  w_use = w_mid;
    case 'rear', w_use = w_rear;
    case 'all',  w_use = w_all;
end

function w = normalise_w(W)
    w = W;
    for m = 1:size(W,2)
        for c = 1:size(W,3)
            sSum = sum(W(:,m,c));
            if sSum==0, w(:,m,c)=1/size(W,1);
            else,       w(:,m,c)=W(:,m,c)./sSum;
            end
        end
    end
end

%% A) Mean d-prime and accuracy per participant  (cluster-specific)
% -----------------------------------------------------------------------
% • d′ = (R − μ_null) / σ_null           (per selected electrode)
% • Electrode set follows WHICHCLUSTER:  mid / rear / all
% • One figure per model × condition:
%     – left y-axis : d′   (blue circles)
%     – right y-axis: acc  (red triangles with SD bars)
% -----------------------------------------------------------------------

% ------------ A.  electrode index to use --------------------------------
switch lower(whichCluster)
    case 'mid',   idx_use = idx_mid;
    case 'rear',  idx_use = idx_rear;
    case 'all',   idx_use = 1:128;
end
E = numel(idx_use);                      % # selected electrodes

% ------------ B.  parameters -------------------------------------------
dprime_thresh = 0.5;
figureID      = 110;
S = numParticipants;
M = size(all_accuracies,2);
C = size(all_accuracies,3);

% ------------ 1.  electrode-wise d′ on the chosen set ------------------
mu_null_sel = squeeze( mean( all_accuracies_null(:,:,:, :,idx_use) , 4) ); % S×M×C×E
sd_null_sel = squeeze(  std( all_accuracies_null(:,:,:, :,idx_use) , 0,4) );
sd_null_sel(sd_null_sel<eps) = eps;

acc_sel     = all_accuracies(:,:,:,idx_use);                             % S×M×C×E
dprime_sel  = (acc_sel - mu_null_sel) ./ sd_null_sel;                    % S×M×C×E

% ------------ 2.  mean across electrodes -------------------------------
dprime_mean = squeeze( mean( dprime_sel , 4 ) );  % S×M×C
acc_mean    = squeeze( mean( acc_sel    , 4 ) );  % S×M×C

% ------------ 3.  plotting loop ----------------------------------------
for m = 1:M
    for c = 1:C
        y_d = dprime_mean(:,m,c);               % d′
        y_a = acc_mean   (:,m,c);               % accuracy

        figure(figureID); clf
        set(gcf,'Position',[100 100 800 400]);

        % -- left axis : d′ --------------------------------------------
        yyaxis left
        plot(1:S, y_d,'bo-','LineWidth',1.2,'MarkerFaceColor','b');
        yline(dprime_thresh,'k--',sprintf('d'' = %.1f',dprime_thresh), ...
              'LabelHorizontalAlignment','left');
        ylabel('Mean d''');
        ylim([min(-0.5,min(y_d)-0.5) , max(y_d)+0.5]);

        % -- right axis : accuracy + SD bars ---------------------------
        yyaxis right
        sd_a = squeeze( std( acc_sel(:,m,c,:) , 0 , 4 ) );  % SD across sel. elec.
        e = errorbar(1:S, y_a, sd_a, 'r^--', ...
                     'LineWidth',0.8,'MarkerFaceColor','r','CapSize',3);
        e.Bar.LineStyle = 'dashed';  e.Bar.LineWidth = 0.5;
        ylabel('Mean accuracy (r)');
        ylim([min(y_a)-0.01 , max(y_a)+0.01]);

        % -- cosmetics --------------------------------------------------
        xlim([0.5 S+0.5]); grid on
        xlabel('Subject');
        title(sprintf('%s – %s  (%s)', ...
              model_names{m}, condition_names{c}, cluster_name));

        % -- optional save ---------------------------------------------
        saveas(figureID, fullfile(d_prime_folder, ...
               sprintf('dprime_accuracy_%s_%s_%s.png', ...
               features{m}, conditions{c}, cluster_name)));

        figureID = figureID + 1;
    end
end

%% B) Plot model weights for each condition, per participant

feature_nums = [1 2 4 5 6 7 8];
features2compute = features(feature_nums);
features2plot = model_names(feature_nums);

% Set titles and file names
if extract_from_full
    plot_title = 'Model weights (extracted from combined model) for Subject ';
else
    plot_title = 'Model weights for Subject ';
end

if strcmpi(sensor_selection, 'grand')
    saveName_sensors = '_averageSensors.png';
elseif strcmpi(sensor_selection, 'separate')
    saveName_sensors = '_modelSensors.png';
elseif strcmpi(sensor_selection, 'specify')
    saveName_sensors = ['_' cluster_name '.png'];
end

% Loop over features
for f = 1:numel(features2compute)
    feature = features2compute{f}; % get feature name

    % RMS over weights if multivariate model
    if size(weights.(feature),1) > 1
        data = squeeze(rms(weights.(feature),1));
    else
        data = squeeze(weights.(feature));
    end
    % RMS over sensors
    data_rms_subj = squeeze(rms(data,2));

    % Loop over participants
    for p = 1:numParticipants
        subject2process = SID{subj(p)};

        % **Plot**
        figure(1000+(f*100)+p);
        for condition = 1:numConds
            subplot(numConds,1,condition);
            plot(timeLags, data(:,:,p,condition));
            hold on;
            plot(timeLags, data_rms_subj(:,p,condition), 'LineWidth',2, 'Color', 'Black');
            xlabel('Time Lag (ms)');
            ylabel('Model Weight Amplitude');
            title(condition_names{condition});
            grid on;
            ylim([min(min(min(data(:,:,p,:)))) * 1.1 max(max(max(data(:,:,p,:)))) * 1.1])
        end
        sgtitle([plot_title num2str(subj(p)) ', ' features2plot{f}]);
        % Save plot
        saveas(1000+(f*100)+p, fullfile(weights_folder, ['TRF_weights' saveName_weights feature '_' subject2process saveName_sensors]));
        close(1000+(f*100)+p)
    end
end

%% C) Plot RMS of model weights per condition (thin=subjects, thick=weighted mean)
% -----------------------------------------------------------------------
feature_nums_plot = [1 2 4 5 6 7 8];
features2compute  = features(feature_nums_plot);
features2plot     = model_names(feature_nums_plot);

if extract_from_full
    plot_title = 'Averaged RMS amplitude (from combined model)';
else
    plot_title = 'Averaged RMS amplitude ';
end

for f = 1:numel(features2compute)
    feat = features2compute{f};

    if size(weights.(feat),1)>1
        rms_subj = squeeze(rms(rms(weights.(feat),1),3));   % nL×S×C
    else
        rms_subj = squeeze(rms(weights.(feat),3));          % nL×S×C
    end

    figure(2000+f*100); clf; set(gcf,'Position',[100 100 700 800]);
    for c = 1:numConds
        w = reshape(w_use(:,feature_nums_plot(f),c),1,[]);
        grandW = sum(rms_subj(:,:,c).*w,2);

        subplot(numConds,1,c); hold on
        plot(timeLags,rms_subj(:,:,c),'LineWidth',1);
        plot(timeLags,grandW,'k','LineWidth',2);
        title(condition_names{c}); grid on
        xlabel('Time Lag (ms)'); ylabel('Model Weights');
        ylim([0, max(rms_subj,[],'all')*1.1]);
    end
    sgtitle([plot_title ', ' features2plot{f}]);
end

% Save
switch lower(sensor_selection)
    case 'grand',    sufSensor = '_averageSensors.png';
    case 'separate', sufSensor = '_modelSensors.png';
    case 'specify',  sufSensor = ['_' cluster_name '.png'];
end
for f = 1:numel(features2compute)
    saveas(2000+f*100, fullfile(weights_folder, ...
           ['TRFweights_participants_' saveName_weights features2compute{f} sufSensor]));
end

%% D) Weighted grand-average RMS of model weights across conditions
% -----------------------------------------------------------------------
% • Subject weights w_use(S × M × C) were created in the d′ section and
%   correspond to the electrode set given by WHICHCLUSTER.
% • If that section has not been run in this MATLAB session, we revert to
%   equal (1/S) weights so the code always runs interactively.
% • For every feature (subplot) and condition:
%       – Curve  = weighted mean RMS across subjects
%       – Stats  = TFCE (but bars/labels now disabled)
% -----------------------------------------------------------------------

% --- TFCE helpers for time-only tests (one pseudo-channel: 'roi') ---
to_ft_time = @(X,t) struct( ...
    'label', {{'roi'}}, ...
    'dimord','rpt_chan_time', ...
    'time',  t(:).', ...
    'trial', permute(reshape(X, size(X,1), 1, size(X,2)), [1 2 3]) );

% Common TFCE config for time series
cfgTFCE_time = [];
cfgTFCE_time.method           = 'montecarlo';
cfgTFCE_time.statistic        = 'depsamplesT';
cfgTFCE_time.correctm         = 'tfce';
cfgTFCE_time.numrandomization = 10;
cfgTFCE_time.alpha            = 0.05;
cfgTFCE_time.parameter        = 'trial';
cfgTFCE_time.tail             = 0;       % two-sided per pre-reg wording
cfgTFCE_time.feedback         = 'text';

% Paired design (A vs B) for S subjects
make_design_AB = @(S) deal([1:S 1:S; ones(1,S) 2*ones(1,S)], 2, 1);  % [design, ivar, uvar]

% ---------- 0.  fall-back weights if the d′ section hasn't run ----------
if ~exist('w_use','var')
    warning('w_use not found – using equal subject weights');
    w_use = ones(numParticipants,numFeatures,numConds) ./ numParticipants;
end

feature_nums     = [1 2 4 5 6 7];
features2compute = features(feature_nums);
features2plot    = model_names(feature_nums);

% Automatically rename 'comb' to 'All features'
for k = 1:numel(features2compute)
    if strcmpi(features2compute{k}, 'comb')
        features2plot{k} = 'All features';
    end
end

colors  = lines(numel(condition_names));

% --- 2 columns, as many rows as needed ---
nFeat = numel(features2compute);
nCols = 2;
nRows = ceil(nFeat / nCols);

figure(3000); clf
set(gcf,'Position',[20 50 800 800]);
t = tiledlayout(nRows, nCols, 'Padding','compact', 'TileSpacing','compact');

pairs     = [1 3 ; 1 2 ; 3 2];                   % A–H , A–L , H–L
pairText  = {'Audio vs High','Audio vs Low','High vs Low'};
pairColor = {'k','r','b'};                       % black, red, blue

for fIdx = 1:numel(features2compute)
    feat = features2compute{fIdx};

    % ---------- (i) RMS per subject, lag, condition --------------------
    W = weights.(feat);                          % nW × nL × Sel × S × C
    if size(W,1) > 1
        rms_subj = squeeze(rms(rms(W,1),3));     % nL × S × C
    else
        rms_subj = squeeze(rms(W,3));            % nL × S × C
    end
    [nL,S,~] = size(rms_subj);

    % ---------- (ii) weighted mean curves ------------------------------
    rms_cond = nan(nL,3);
    for c = 1:3
        w = w_use(:,feature_nums(fIdx),c);       % S × 1
        rms_cond(:,c) = sum(rms_subj(:,:,c).*w',2);
    end

    % ---------- (iii) statistics – TFCE across time (still runs) -------
    maskTFCE = cell(1,3);
    S = size(rms_subj, 2);
    for c = 1:3
        Xc = rms_subj(:,:,c).';
        dataCond{c} = to_ft_time(Xc, timeLags);
    end
    [designAB, ivar, uvar] = make_design_AB(S);

    for p = 1:3
        A = pairs(p,1);  B = pairs(p,2);
        cfg = cfgTFCE_time;
        cfg.design = designAB;  cfg.ivar = ivar;  cfg.uvar = uvar;
        stat = ft_timelockstatistics(cfg, dataCond{A}, dataCond{B});
        maskTFCE{p} = logical(stat.mask(:))';
    end

    % ---------- (iv) plotting ------------------------------------------
    nexttile;
    hold on;
    set(gca,'ColorOrder',colors);
    plot(timeLags, rms_cond,'LineWidth',3);
    grid on
    title(features2plot{fIdx},'FontSize',16);

    yl   = [0, max(rms_cond,[],'all')*1.1];
    ylim(yl);

    %{
    % --- COMMENTED OUT: draw TFCE bars ---
    yAdj = yl(1) + diff(yl).* [0.15 0.18 0.20];
    for p = 1:3
        draw_bar(maskTFCE{p}, yAdj(p), 4, timeLags, pairColor{p});
    end

    % --- COMMENTED OUT: contrast labels ---
    midX  = mean(timeLags);
    dx    = (max(timeLags)-min(timeLags))/3;
    yTxt  = yl(1) + diff(yl)*0.12;
    for p = 1:3
        text(midX + (p-2)*dx, yTxt, pairText{p}, ...
             'HorizontalAlignment','center', 'Color',pairColor{p}, 'FontSize',9);
    end
    %}

    legend(condition_names,'Location','Northeast','FontSize',12);
end

xlabel(t,'Time Lag (ms)','FontSize',16);
ylabel(t,'RMS of model weight','FontSize',16);
sgtitle(sprintf('Grand-average RMS (%s electrodes)',cluster_name), ...
        'FontSize',14);

% ---------- helper (still present, but unused since bars are off) ------
function draw_bar(mask,y,lnw,tVec,clr)
    mask = mask(:)';                      
    if ~any(mask), return; end
    edges = diff([false mask false]);
    sIdx  = find(edges==1);
    eIdx  = find(edges==-1)-1;
    for k = 1:numel(sIdx)
        x1 = tVec(sIdx(k));  x2 = tVec(eIdx(k));
        if x1 == x2, x2 = x2 + eps; end
        line([x1 x2],[y y],'Color',clr,'LineWidth',lnw,'HandleVisibility','off');
    end
end

% Save
switch lower(sensor_selection)
    case 'grand',    sufSensor = '_averageSensors.png';
    case 'separate', sufSensor = '_modelSensors.png';
    case 'specify',  sufSensor = ['_' cluster_name '.png'];
end
saveas(3000, fullfile(weights_folder, ['TRFweights_averageAll' saveName_weights sufSensor]));
