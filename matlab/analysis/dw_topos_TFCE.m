%% 0) Initialise parameters (run once)
es_batch_init;

% Clean path and prioritise FT SPM12 MEX
restoredefaultpath
addpath('/Volumes/cisc1/projects/sohoglu_moteeg1/exp1/scripts_eeg/ft_shims', '-begin');
addpath('/Volumes/cisc1/projects/sohoglu_moteeg1/exp1/scripts_eeg/fieldtrip'); ft_defaults
% Ensure SPM12 (with mex) is early; demote old SPMs if present
ftroot = fileparts(which('ft_defaults'));
addpath(fullfile(ftroot,'external','spm12'), '-begin')
p8 = fullfile(ftroot,'external','spm8');
p2 = fullfile(ftroot,'external','spm2');
if exist(p8,'dir'), rmpath(p8); end
if exist(p2,'dir'), rmpath(p2); end
rehash toolboxcache
which spm_bwlabel -all

addpath('./fieldtrip');

% ------ paths ------
TRF_folder        = 'TRF_updatedMarch2025_modelling';
maxSensor_folder  = 'max_sensors_files';
modelFiles_folder = 'all_model_files';
topos_folder      = 'topos_TFCE';
spectral_folder   = fullfile('spectral_data','data');

% ------ analysis parameters ------
model_names        = {'env','envOnset','envComb','phS','phOnset', ...
                      'wordS','wordOnset','comb'};
condition_names    = {'audio','visualLow','visualHigh'};

subj             = included_subjects;
num_participants = numel(subj);
num_models       = numel(model_names);

plot_unique_contributions = true; % plot unique contributions (full model minus reduced model)

% ------ figure formatting (edit here once, affects all plots) ------
cbWidthFactor   = 1.0;               % >1 makes the colorbar thicker; 1 = default
cbLabelFontSize = 14;                % colorbar label font size
titleFontSize   = 14;                % sgtitle size
tilePadding     = 'compact';         % 'compact' or 'tight'
tileSpacing     = 'compact';         % 'compact' or 'tight'
figsize_row     = [100 100 1300 350];
figsize_large   = [100 100 1200 800];
figsize_square  = [100 100 800  800];
dpi             = 300;

% ------ highlight clusters (for Section D) ------
cluster1 = {'B29' 'B30' 'B28' 'C5' 'C4' 'C3' 'C6' 'B27' 'B31' 'D12' 'B32' 'C2' ...
            'C11' 'D2' 'C23' 'D13' 'C10' 'C12' 'C24' 'D4' 'D3' 'D1'}';
cluster2 = {'D32' 'D31' 'A12' 'A15' 'A13' 'A11' 'A10' 'A14' 'A23' 'B9' ...
            'A16' 'A25' 'A24' 'D30' 'A26' 'A27' 'A28' 'A22' 'A9' 'A29'}';

if plot_unique_contributions
    model_saveName = 'uniqueContributions';
    model_title    = 'Unique Contributions';
else
    model_saveName = 'modelAccuracies';
    model_title    = 'Model Accuracies';
end

% ------ Set up FieldTrip layout ------
cfg = []; cfg.layout = 'biosemi128.lay';
layout = ft_prepare_layout(cfg);
labels = layout.label(1:128); % drop marker electrodes

% ---- TFCE neighbours & base cfg ----
cfg_n = [];
cfg_n.layout = layout;
cfg_n.method = 'triangulation';
neighbours = ft_prepare_neighbours(cfg_n);

% permutations / tail: edit if you have directional priors
nPermTFCE = 2000;
tfceTail  = 0;         % 0=two-sided; use -1 or +1 for one-sided if justified

base_cfg_tfce                 = [];
base_cfg_tfce.method          = 'montecarlo';
base_cfg_tfce.statistic       = 'depsamplesT';
base_cfg_tfce.correctm        = 'tfce';
base_cfg_tfce.numrandomization= nPermTFCE;
base_cfg_tfce.alpha           = 0.05;
base_cfg_tfce.parameter       = 'trial';
base_cfg_tfce.neighbours      = neighbours;
base_cfg_tfce.channel         = labels(1:128);
base_cfg_tfce.feedback        = 'text';    % shows permutation progress

% paired design (A vs B) with n subjects; we'll use B=zeros for one-sample
designTFCE = []; 
designTFCE(1,:) = [1:num_participants  1:num_participants];
designTFCE(2,:) = [ones(1,num_participants)  2*ones(1,num_participants)];
ivarTFCE = 2;
uvarTFCE = 1;

% helper to wrap S×128 into a timelock structure (rpt_chan_time)
to_ft = @(X) struct('label',{labels(1:128)}, 'dimord','rpt_chan_time', ...
                    'time',0, 'trial',permute(reshape(X,size(X,1),128,1),[1 2 3]));
zeros_ft = to_ft( zeros(num_participants,128) );   % reusable zero template

% =========================
% Minimal colorbar helper (default ticks/notation)
% =========================
function applyColorbar(cb, labelText, cbWidthFactor, labelFS)
    % Keep MATLAB defaults for ticks and scientific notation.
    if nargin>=2 && ~isempty(labelText)
        ylabel(cb, labelText, 'FontSize', labelFS);
    end
    % Optional: make the colorbar thicker (keep right edge fixed)
    if ~isempty(cbWidthFactor) && cbWidthFactor > 1
        oldUnits = cb.Units; cb.Units = 'normalized';
        pos = cb.Position;   % [x y w h]
        newW = pos(3)*cbWidthFactor;
        dx   = newW - pos(3);
        pos(1) = pos(1) - dx; pos(3) = newW;
        cb.Position = pos; cb.Units = oldUnits;
    end
end

% =========================
% Save helper (PNG + Vector PDF; EMF on Windows when available)
% =========================
function save_png_and_vector(figHandle, basepath_png, basepath_pdf_or_emf, dpi)
    % PNG (raster)
    exportgraphics(figHandle, [basepath_png '.png'], 'Resolution', dpi);

    % Vector export: try EMF on Windows; otherwise PDF vector
    if ispc
        try
            % EMF (editable/un-groupable in PowerPoint on Windows)
            print(figHandle, '-dmeta', [basepath_pdf_or_emf '.emf'], sprintf('-r%d', dpi));
        catch
            % Fallback to PDF vector
            exportgraphics(figHandle, [basepath_pdf_or_emf '.pdf'], 'ContentType', 'vector');
        end
    else
        % macOS/Linux: PDF vector
        exportgraphics(figHandle, [basepath_pdf_or_emf '.svg'], 'ContentType', 'vector');
    end
end

%% 1) Load all participant data (run once)
model_acc_abs  = nan(num_participants,num_models,3,128);
model_acc_uniq = nan(num_participants,num_models,3,128);
model_acc_null = nan(num_participants,num_models,3,100,128);
spectral_mean  = nan(num_participants,3,128);

for s = 1:num_participants
    sid = SID{subj(s)};

    load(fullfile(pathstem,TRF_folder,maxSensor_folder, ...
         sprintf('maxSensors_%s_new.mat',sid)));

    load(fullfile(pathstem,TRF_folder,modelFiles_folder, ...
         sprintf('allModelData_%s.mat',sid)),'models_null');

    load(fullfile(pathstem,spectral_folder, ...
         sprintf('neuralPower_7to13_%s.mat',sid)),'spectral_data');

    for m = 1:num_models
        mdl      = model_names{m};
        mdl_sub  = [mdl '_sub'];

        for c = 1:3
            cond = condition_names{c};

            r      = sensorData.(mdl).(cond);
            r_null = models_null.(mdl).(cond).nullr;   % [nPerm × 128]

            model_acc_abs(s,m,c,:)    = r;
            model_acc_null(s,m,c,:,:) = r_null;

            if m < num_models
                r_sub  = sensorData.(mdl_sub).(cond);
                r_comb = sensorData.comb.(cond);
                model_acc_uniq(s,m,c,:) = r_comb - r_sub;
            else
                model_acc_uniq(s,m,c,:) = r; % use comb model as is
            end
        end
    end

    % alpha (7-13 Hz) per condition
    spectral_mean(s,1,:) = mean(spectral_data.mean_audio_spectra     ,1);
    spectral_mean(s,2,:) = mean(spectral_data.mean_visualLow_spectra ,1);
    spectral_mean(s,3,:) = mean(spectral_data.mean_visualHigh_spectra,1);
end

if plot_unique_contributions
    model_acc = model_acc_uniq;
else
    model_acc = model_acc_abs;
end

%% A) Single-condition topographies
stageStart = tic;
selected_models = [1 2 4 5 6 7];

numSel          = numel(selected_models);
acc_avg         = squeeze( mean(model_acc(:,selected_models,:,:),1) );  % M×C×128
stats_single    = struct();

for i = 1:numSel
    mdlIdx = selected_models(i);
    mdlLab = model_names{mdlIdx};

    for c = 1:3
        r = squeeze( model_acc(:,mdlIdx,c,:) );      % S × 128

        if plot_unique_contributions && mdlIdx < num_models
            diffMat = r;                             % FULL-REDUCED, test vs 0
        else
            r_null  = squeeze( model_acc_null(:,mdlIdx,c,:,:) ); % S × P × 128
            mu_null = squeeze( mean(r_null,2) );                 % S × 128
            diffMat = r - mu_null;
        end

        dataA = to_ft(diffMat);
        dataB = zeros_ft;

        cfg = base_cfg_tfce;
        cfg.design = designTFCE;
        cfg.ivar   = ivarTFCE;
        cfg.uvar   = uvarTFCE;
        cfg.tail   = tfceTail;

        stat = ft_timelockstatistics(cfg, dataA, dataB);

        stats_single.(mdlLab).p{c}    = stat.prob(:).';
        stats_single.(mdlLab).adjp{c} = stat.prob(:).';
        stats_single.(mdlLab).mask{c} = logical(stat.mask(:).');
        stats_single.(mdlLab).stat{c} = stat.stat(:).';
    end
end

if plot_unique_contributions, cmap = parula; else, cmap = hot; end

for i = 1:numSel
    mdlLab = model_names{ selected_models(i) };
    row    = squeeze( acc_avg(i,:,:) );                       % 3 × 128

    if plot_unique_contributions
        clim = [-max(abs(row(:)))  max(abs(row(:)))];
        cbLabel = 'Δ accuracy (r)';
    else
        clim = [min(0, min(row(:)))  max(row(:))];
        cbLabel = 'Model accuracy (r)';
    end

    figure(110+i); clf
    set(gcf,'Position',figsize_row);
    tiledlayout(1,3,'Padding',tilePadding,'TileSpacing',tileSpacing);
    sgtitle( sprintf('%s across conditions, (%s)', model_title , mdlLab), 'FontSize', titleFontSize );

    for c = 1:3
        nexttile
        dataTopo = [];
        dataTopo.avg   = row(c,:);
        dataTopo.time  = 0;
        dataTopo.label = labels;
        dataTopo.dimord= 'chan_time';

        cfg=[];
        cfg.layout   = layout;
        cfg.colorbar = 'no';
        cfg.zlim     = clim;
        cfg.comment  = 'no';
        cfg.marker   = 'off';
        cfg.style    = 'straight';
        cfg.figure   = 'gca';
        cfg.colormap = cmap;
        cfg.highlight       = 'on';
        cfg.highlightchannel= labels( stats_single.(mdlLab).mask{c} );

        ft_topoplotER(cfg,dataTopo);
        title(condition_names{c},'FontSize',11);
    end

    cb = colorbar('eastoutside');
    applyColorbar(cb, cbLabel, cbWidthFactor, cbLabelFontSize);
end

for m = 1:numSel
    f = figure(110+m);
    base_png = fullfile(pathstem,TRF_folder,topos_folder, ...
        sprintf('newLambdas_Topo_single_%s_%s', model_names{selected_models(m)}, model_saveName));
    saveas(110+m, [base_png '.png']);  % convenience PNG via saveas
    save_png_and_vector(f, base_png, base_png, dpi);
end
elapsed = toc(stageStart);  
fprintf('\n\nStage A finished in %.2f s (%.2f min)\n\n', elapsed, elapsed/60);

%% B) Condition-difference topographies
stageStart = tic;

selected_models = [1 2 4 5 6 7 8];
comparisons = { ...
    [1 3] , 'audio – visualHigh' ; ...
    [1 2] , 'audio – visualLow'  ; ...
    [3 2] , 'visualHigh – visualLow' };

numSel    = numel(selected_models);
diff_mean = nan(numSel,3,128);
stats_diff = struct();

for i = 1:numSel
    mdlIdx = selected_models(i);
    mdlLab = model_names{mdlIdx};
    stats_diff.(mdlLab) = struct();

    for k = 1:3
        pair = comparisons{k,1};   % [condA condB]
        A = pair(1);  B = pair(2);

        rA = squeeze( model_acc(:,mdlIdx,A,:) );   % S × 128
        rB = squeeze( model_acc(:,mdlIdx,B,:) );   % S × 128

        if ~plot_unique_contributions || (plot_unique_contributions && mdlIdx == num_models)
            muA = squeeze( mean( squeeze(model_acc_null(:,mdlIdx,A,:,:)) , 2) );
            muB = squeeze( mean( squeeze(model_acc_null(:,mdlIdx,B,:,:)) , 2) );
            rA_bc = rA - muA;   rB_bc = rB - muB;
        else
            rA_bc = rA;  rB_bc = rB;
        end

        diffSubj = rA_bc - rB_bc;                          % S × 128
        diff_mean(i,k,:) = mean(diffSubj,1,'omitnan');

        dataA = to_ft(rA_bc);
        dataB = to_ft(rB_bc);

        cfg = base_cfg_tfce;
        cfg.design = designTFCE;
        cfg.ivar   = ivarTFCE;
        cfg.uvar   = uvarTFCE;
        cfg.tail   = tfceTail;

        stat = ft_timelockstatistics(cfg, dataA, dataB);

        stats_diff.(mdlLab).p{k}    = stat.prob(:).';
        stats_diff.(mdlLab).adjp{k} = stat.prob(:).';
        stats_diff.(mdlLab).mask{k} = logical(stat.mask(:).');
        stats_diff.(mdlLab).stat{k} = stat.stat(:).';
    end
end

cmap = parula;

for i = 1:numSel
    mdlLab  = model_names{ selected_models(i) };
    rowDiff = squeeze( diff_mean(i,:,:) );     % 3 × 128

    zLim_i = max(abs(rowDiff(:)));
    if zLim_i < eps, zLim_i = eps; end
    clim = [-zLim_i zLim_i];

    figure(210+i); clf
    set(gcf,'Position',figsize_row);
    tiledlayout(1,3,'Padding',tilePadding,'TileSpacing',tileSpacing);

    if plot_unique_contributions && (selected_models(i) ~= num_models)
        ttl     = ['Unique contribution differences – ' mdlLab];
        cbLabel = 'Δ unique accuracy (r)';
    else
        ttl     = ['Accuracy differences – ' mdlLab];
        cbLabel = 'Accuracy difference (r)';
    end
    sgtitle(ttl,'FontSize',titleFontSize);

    for k = 1:3
        nexttile
        dataTopo=[]; 
        dataTopo.avg   = rowDiff(k,:);
        dataTopo.time  = 0;
        dataTopo.label = labels;
        dataTopo.dimord= 'chan_time';

        sig_chan = labels( stats_diff.(mdlLab).mask{k} );

        cfg=[];
        cfg.layout=layout;
        cfg.colorbar='no';
        cfg.zlim=clim;
        cfg.comment='no';
        cfg.marker='off';
        cfg.style='straight';
        cfg.figure='gca';
        cfg.colormap=cmap;
        cfg.highlight='on';
        cfg.highlightchannel=sig_chan;

        ft_topoplotER(cfg,dataTopo);
        title(comparisons{k,2},'FontSize',11);
    end

    cb = colorbar('eastoutside');
    applyColorbar(cb, cbLabel, cbWidthFactor, cbLabelFontSize);
end

for m = 1:numSel
    f = figure(210+m);
    base_png = fullfile(pathstem,TRF_folder,topos_folder, ...
        sprintf('newLambdas_Topo_diff_%s_%s', model_names{selected_models(m)}, model_saveName));
    saveas(210+m, [base_png '.png']);
    save_png_and_vector(f, base_png, base_png, dpi);
end
elapsed = toc(stageStart);  
fprintf('\n\nStage B finished in %.2f s (%.2f min)\n\n', elapsed, elapsed/60);

%% C) Per-participant topographies
figureID = 310;

for m_idx = 1:num_models
    for c_idx = 1:3

        subjMat = squeeze( model_acc(:, m_idx , c_idx , :) );   % [S × 128]

        if plot_unique_contributions
            zLim = max(abs(subjMat(:)));
            if zLim < eps, zLim = eps; end
            zLimsFig = [-zLim zLim];
            cmapC = parula;
            cbLabelC = 'Δ accuracy (r)';
        else
            zMin = min(subjMat(:));
            zMax = max(subjMat(:));
            if abs(zMax - zMin) < eps, zMax = zMin + eps; end
            zLimsFig = [min(0,zMin)  zMax];
            cmapC = hot;
            cbLabelC = 'Model accuracy (r)';
        end

        figure( figureID ); clf
        set( gcf , 'Position' , figsize_large );

        rows = ceil( sqrt( num_participants ) );
        cols = ceil( num_participants / rows );

        for s = 1:num_participants
            dataTopo        = [];
            dataTopo.avg    = subjMat(s,:);
            dataTopo.time   = 0;
            dataTopo.label  = labels;
            dataTopo.dimord = 'chan_time';

            cfg=[];
            cfg.layout   = layout;
            cfg.colorbar = 'no';
            cfg.colormap = cmapC;
            cfg.zlim     = zLimsFig;
            cfg.comment  = 'no';
            cfg.marker   = 'off';
            cfg.style    = 'straight';
            cfg.figure   = 'gca';

            subplot( rows , cols , s );
            ft_topoplotER( cfg , dataTopo );
            title( sprintf('Subj %d', subj(s)) , 'FontSize',8 );
        end

        cb = colorbar('eastoutside');
        applyColorbar(cb, cbLabelC, cbWidthFactor, cbLabelFontSize);

        sgtitle( sprintf('%s per participant – %s – %s', ...
                 model_title, model_names{m_idx}, condition_names{c_idx}), ...
                 'FontSize', titleFontSize );

        f = figure(figureID);
        base_png = fullfile(pathstem,TRF_folder,topos_folder, ...
            sprintf('newLambdas_Topo_participants_%s_%s_%s', ...
            model_names{m_idx}, condition_names{c_idx}, model_saveName));
        saveas(figureID, [base_png '.png']);
        save_png_and_vector(f, base_png, base_png, dpi);

        figureID = figureID + 1;
    end
end

%% D) Grand-average accuracy topography
load(fullfile(pathstem,TRF_folder,maxSensor_folder,'maxSensors_grand_average.mat'));

% --- tick label size control for this section ---
tickFontSizeD = 16;   % <— increase/decrease this to change tick label size

topoData      = average_R;            % must exist in the .mat
highlightChan = [cluster1 ; cluster2];
zLimD         = [0 max(topoData)];

dataTopo=[]; dataTopo.avg=topoData; dataTopo.time=0; dataTopo.label=labels; dataTopo.dimord='chan_time';

figure(410);
clf;
set(gcf,'Position',figsize_square);

cfg=[];
cfg.layout=layout;
cfg.colorbar='yes';
cfg.zlim=zLimD;
cfg.comment='no';
cfg.marker='labels';
cfg.style='straight';
cfg.highlight='on';
cfg.highlightchannel=highlightChan;
ft_topoplotER(cfg,dataTopo);
title('Grand-average – speech models','FontWeight','bold');

% Colorbar + label
cb = colorbar('eastoutside');
applyColorbar(cb, 'Model accuracy (r)', cbWidthFactor, cbLabelFontSize);

% --------- NEW: enlarge tick labels (axes + colorbar) ----------
set(gca,'FontSize',tickFontSizeD);  % axes tick labels
set(cb, 'FontSize',tickFontSizeD);  % colorbar tick labels
% ---------------------------------------------------------------

f = figure(410);
base_png = fullfile(pathstem,TRF_folder,topos_folder,'Topo_grandAverage_speech');
% saveas(410, [base_png '.png']);
% save_png_and_vector(f, base_png, base_png, dpi);

%% E)  Alpha power – single-condition topographies  (dB scale)
alpha_db      = 10 * log10( spectral_mean + eps );        % S × C × 128
alpha_db_avg  = squeeze( mean( alpha_db , 1 ) );          % 3 × 128
zMinE = min( alpha_db_avg(:) );
zMaxE = max( alpha_db_avg(:) );

figure(510); clf
set( gcf , 'Position' , [100 100 1400 400] );

tiledlayout( 1 , 3 , 'Padding',tilePadding,'TileSpacing',tileSpacing );
sgtitle(['Alpha power (8–12 Hz) per condition, using log transform ' ...
    'because variation across electrodes is small'], 'FontSize', titleFontSize);

for c = 1:3
    nexttile

    dataTopo=[];
    dataTopo.avg    = alpha_db_avg(c,:);
    dataTopo.time   = 0;
    dataTopo.label  = labels;
    dataTopo.dimord = 'chan_time';

    cfg=[];
    cfg.layout=layout;
    cfg.colorbar='no';
    cfg.zlim=[zMinE zMaxE];
    cfg.comment='no';
    cfg.marker='off';
    cfg.style='straight';
    cfg.figure='gca';
    cfg.colormap=parula;

    ft_topoplotER( cfg , dataTopo );
    title( condition_names{c} , 'FontSize',11 );
end

cb = colorbar('eastoutside');
applyColorbar(cb, 'Alpha Power (dB) relative to 1\muV^2', cbWidthFactor, cbLabelFontSize);

f = figure(510);
base_png = fullfile(pathstem,TRF_folder,topos_folder,'Topo_alpha_dB');
saveas(510, [base_png '.png']);
save_png_and_vector(f, base_png, base_png, dpi);

%% F)  Alpha power – condition-difference topographies
condPairs = { ...
    {'audio','visualHigh'}    , 'audio – visualHigh'  ; ...
    {'audio','visualLow' }    , 'audio – visualLow'   ; ...
    {'visualHigh','visualLow'}, 'visualHigh – visualLow' };

diff_mean = nan( 3 , 128 );
diff_mask = false( 3 , 128 );

for k = 1:3
    cA = find( strcmp(condition_names, condPairs{k,1}{1}) );   % first  condition
    cB = find( strcmp(condition_names, condPairs{k,1}{2}) );   % second condition

    diffMat = spectral_mean(:,cA,:) - spectral_mean(:,cB,:);   % S × 128  (A−B)
    diff_mean(k,:) = mean( diffMat , 1 );

    [~,p] = ttest( diffMat );
    [mask,~,~] = fdr_bh( p );
    diff_mask(k,:) = mask;
end

zLimF = max( abs( diff_mean(:) ) );
clim = [-zLimF zLimF];

figure(520); clf
set( gcf , 'Position' , [100 100 1400 400] );

tiledlayout( 1 , 3 , 'Padding',tilePadding,'TileSpacing',tileSpacing );
sgtitle('Alpha power (8–12 Hz) across conditions', 'FontSize', titleFontSize);

for k = 1:3
    nexttile

    dataTopo=[];
    dataTopo.avg   = diff_mean(k,:);
    dataTopo.time  = 0;
    dataTopo.label = labels;
    dataTopo.dimord= 'chan_time';

    cfg=[];
    cfg.layout=layout;
    cfg.colorbar='no';
    cfg.zlim=clim;
    cfg.comment='no';
    cfg.marker='off';
    cfg.style='straight';
    cfg.figure='gca';
    cfg.colormap=parula;
    cfg.highlight='on';
    cfg.highlightchannel = labels( diff_mask(k,:) );

    ft_topoplotER( cfg , dataTopo );
    title( condPairs{k,2} , 'FontSize',11 );
end

cb = colorbar('eastoutside');
applyColorbar(cb, 'Alpha Power (\muV^2)', cbWidthFactor, cbLabelFontSize);

f = figure(520);
base_png = fullfile(pathstem,TRF_folder,topos_folder,'Topo_alphaDiff_raw');
saveas(520, [base_png '.png']);
save_png_and_vector(f, base_png, base_png, dpi);
