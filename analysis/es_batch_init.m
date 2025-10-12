%% Set up global variables and subject definitions

clearvars;

% other parameters
fs = 2048; % Sampling rate at acquisition
fs_new = 256; % downsampled sampling rate

% add required paths
addpath('./spm12');
addpath('./NoiseTools');
addpath('./utilities');
addpath('./estools');
addpath('./nsltools');
% addpath('./mTRF_1.5');
addpath('./mtrf');

% define paths
rawpathstem = '../eeg_files/raw_eeg/';
pathstem = '../eeg_files/processed_eeg';
behaviourstem = '../behavioural_files';

% define subjects and blocks
cnt = 0; % never comment this

% define excluded subjects
bad_eeg_subjects = [2 9 5];
bad_MOT_subjects = [3 8 18 22 23 27 28 30 31];
excluded_subjects = [bad_eeg_subjects, bad_MOT_subjects];

cnt = cnt + 1;
fileName{cnt} = 'S1_MOT_20241030';              % EEG file
SID{cnt} = 'subj01';                            % subject ID
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};      % block numbers when imported
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};     % block numbers when saved 
badeeg{cnt}{1} = {'B15' 'D12' 'D19' 'D28'};     % bad electrode channels per block
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'B15' 'B18' 'C29' 'D23'};
badeeg{cnt}{4} = {'B15' 'D6'};
badeeg{cnt}{5} = {'A4' 'B15' 'D19'};
badeeg{cnt}{6} = {'A3' 'A5' 'B10' 'B12' 'B15' 'B18' 'C6' 'C30' 'D28'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S2_MOT_20241031';
SID{cnt} = 'subj02';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'A25' 'A30' 'B9'};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {'A30' 'B21'};
badeeg{cnt}{6} = {'A30' 'B21'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S3_MOT_20241031';
SID{cnt} = 'subj03';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B7' 'B11' 'B13' 'C5' 'C30' 'D6' 'D7' 'D9'};
badeeg{cnt}{2} = {'B7' 'B8' 'B11' 'B15' 'B26' 'C7' 'C29' 'C30'};
badeeg{cnt}{3} = {'B8' 'B9' 'B11' 'B12' 'B15' 'B18' 'B26' 'B27' 'C5' 'C7' 'D12'};
badeeg{cnt}{4} = {'A20' 'A21' 'A22' 'A23' 'A24' 'B8' 'B9' 'B11' 'B15' 'B26' 'C7' 'D6' 'D7' 'D13'};
badeeg{cnt}{5} = {'B8' 'B11' 'B12' 'B26' 'C7' 'D13'};
badeeg{cnt}{6} = {'A11' 'A21' 'A22' 'B8' 'B9' 'B11' 'B15' 'B26' 'B28' 'C7' 'C10' 'D7' 'D12' 'D13'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% Both visualHigh blocks are bad, so exclude

cnt = cnt + 1;
fileName{cnt} = 'S4_MOT_20241101';
SID{cnt} = 'subj04';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A8' 'A28' 'B16' 'C23'};
badeeg{cnt}{2} = {'A8'};
badeeg{cnt}{3} = {'D25'};
badeeg{cnt}{4} = {'A17' 'A24' 'A28' 'A30' 'D7'};
badeeg{cnt}{5} = {'A8' 'B11' 'C30' 'D7'};
badeeg{cnt}{6} = {'A8' 'A28'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S5_MOT_20241101';
SID{cnt} = 'subj05';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'}; % bad MOT - Block 1 (visualHigh)
badeeg{cnt}{1} = {'B28' 'C6' 'D11' 'D32'};
badeeg{cnt}{2} = {'C6' 'D26'};
badeeg{cnt}{3} = {'B9' 'B13' 'B14' 'B27'};
badeeg{cnt}{4} = {'A13' 'A14' 'A15' 'A16' 'A23' 'A24' 'A25' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'B7' 'B8' 'B9' 'B27' 'B28' 'C8' 'C17' 'C18' 'C29' 'C30'};
badeeg{cnt}{5} = {'A26' 'B9'};
badeeg{cnt}{6} = {'A13' 'B9' 'D26'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% Block 1 excluded due to bad MOT, block 4 excluded due to bad EEG, so
% excluded

cnt = cnt + 1;
fileName{cnt} = 'S6_MOT_20241106';
SID{cnt} = 'subj06';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B15' 'B16' 'D4' 'D30' 'D31'};
badeeg{cnt}{2} = {'A10' 'B15' 'C30' 'D30'};
badeeg{cnt}{3} = {'A10' 'A18' 'B15' 'D30'};
badeeg{cnt}{4} = {'A10' 'A18' 'B15' 'C8' 'C29' 'C30' 'D22' 'D31' 'D32'};
badeeg{cnt}{5} = {'A12' 'A18' 'B7' 'B9' 'B14' 'B15' 'D8' 'D24' 'D32'};
badeeg{cnt}{6} = {'A10' 'A11' 'A12' 'A18' 'B10' 'B11' 'B15' 'D8' 'D24' 'D30'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S7_MOT_20241107';
SID{cnt} = 'subj07';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'}; % bad MOT - Block 3 (visualHigh)
badeeg{cnt}{1} = {'A30' 'A31' 'A32' 'D2' 'D6'};
badeeg{cnt}{2} = {'A30' 'A31' 'A32'};
badeeg{cnt}{3} = {'A30' 'A31' 'A32' 'C3'};
badeeg{cnt}{4} = {'A30' 'A31' 'A32'};
badeeg{cnt}{5} = {'A30' 'A31' 'A32'};
badeeg{cnt}{6} = {'A30' 'A31' 'A32' 'D6'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% Participant wasn't listening to audio for first part of block 2 as she mistakenly thought it was the visual condition

cnt = cnt + 1;
fileName{cnt} = 'S8_MOT_20241108';
SID{cnt} = 'subj08';
blocksin{cnt} = {'1' '2' '3'};
blocksout{cnt} = {'1' '2' '3'};
badeeg{cnt}{1} = {'A13' 'A30' 'A32'};
badeeg{cnt}{2} = {'A13' 'A30' 'A32' 'A26' 'A27' 'B24' 'D27' 'D29'};
badeeg{cnt}{3} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
% Both visual blocks excluded due to bad MOT, also bad EEG, so exluded

cnt = cnt + 1;
fileName{cnt} = 'S9_MOT_20241108';
SID{cnt} = 'subj09';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'3' '5' '6'};
badeeg{cnt}{1} = {'B27' 'B29' 'C10' 'C15' 'C20' 'D3' 'D8' 'D21' 'D22' 'D23' 'D25' 'D26'}; % excluded
badeeg{cnt}{2} = {}; % excluded
badeeg{cnt}{3} = {'B29'};
badeeg{cnt}{4} = {}; % excluded
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% Multiple bad EEG, so excluded

cnt = cnt + 1;
fileName{cnt} = 'S10_MOT_20241114';
SID{cnt} = 'subj10';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'}; % bad MOT - Block 2 (visualHigh)
badeeg{cnt}{1} = {'B14' 'B31' 'D8' 'D10'};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'B14' 'B31' 'D8'};
badeeg{cnt}{4} = {'B14' 'B31' 'D8'};
badeeg{cnt}{5} = {'A9' 'D8'};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S11_MOT_20241115';
SID{cnt} = 'subj11';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3'}; % bad MOT - Block 6 (visualHigh)
badeeg{cnt}{1} = {'B6'};
badeeg{cnt}{2} = {'B18'};
badeeg{cnt}{3} = {};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {'A22' 'B6'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S12_MOT_20241122';
SID{cnt} = 'subj12';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'C21' 'D8' 'D24'};
badeeg{cnt}{2} = {'B12' 'C21' 'D8'};
badeeg{cnt}{3} = {'B12' 'C3' 'C21' 'D8'};
badeeg{cnt}{4} = {'A15' 'D17'};
badeeg{cnt}{5} = {'A15' 'C3' 'C6' 'D17'};
badeeg{cnt}{6} = {'A15' 'B12' 'D25'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S13_MOT_20241129';
SID{cnt} = 'subj13';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'C24' 'D13'};
badeeg{cnt}{2} = {'A25' 'C23' 'C24' 'D20'};
badeeg{cnt}{3} = {'C1' 'C24' 'C30' 'D19' 'D29'};
badeeg{cnt}{4} = {'C1' 'D20'};
badeeg{cnt}{5} = {'C1' 'C11'};
badeeg{cnt}{6} = {'A25' 'B9' 'C30'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S14_MOT_20241129';
SID{cnt} = 'subj14';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B9' 'C8' 'C9' 'C10' 'C16' 'C17' 'C30'};
badeeg{cnt}{2} = {'A32' 'B18' 'C8' 'C16' 'C17' 'C30'};
badeeg{cnt}{3} = {'A2' 'A32' 'A4' 'C6' 'C9' 'C30'};
badeeg{cnt}{4} = {'A32' 'C9' 'C30'};
badeeg{cnt}{5} = {'A32' 'D9' 'D12'};
badeeg{cnt}{6} = {'A10' 'A12' 'A15' 'B5' 'B6' 'B9' 'B10' 'B11' 'C8' 'C16' 'C17' 'C30'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S15_MOT_20250129';
SID{cnt} = 'subj15';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'D19'};
badeeg{cnt}{2} = {'A5' 'C3' 'C5' 'C11' 'D13'};
badeeg{cnt}{3} = {'D13'};
badeeg{cnt}{4} = {'A21' 'C4' 'C5' 'D10' 'D11' 'D26' 'D27' 'D28'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {'C4'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S16_MOT_20250129';
SID{cnt} = 'subj16';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A30' 'A31' 'A32' 'B12' 'B14' 'B16' 'B17'};
badeeg{cnt}{2} = {'A30' 'A31' 'A32' 'B24'};
badeeg{cnt}{3} = {'A30' 'A31' 'A32'};
badeeg{cnt}{4} = {'A28' 'A30' 'A31' 'A32'};
badeeg{cnt}{5} = {'A15' 'A23' 'A28' 'A30' 'A31' 'A32' 'B3' 'B9'};
badeeg{cnt}{6} = {'A28' 'A30' 'A31' 'A32' 'B27'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S17_MOT_20250205';
SID{cnt} = 'subj17';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {'D19' 'D30'};
badeeg{cnt}{3} = {'A12' 'A13' 'D30'};
badeeg{cnt}{4} = {'A9' 'A13' 'D30'};
badeeg{cnt}{5} = {'A9' 'A13' 'C3'};
badeeg{cnt}{6} = {'A9' 'A13' 'A20'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S18_MOT_20250205';
SID{cnt} = 'subj18';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'C5' 'C7' 'D6' 'D7'};
badeeg{cnt}{2} = {'C5' 'C7' 'D6' 'D7'};
badeeg{cnt}{3} = {'C5' 'C7' 'D6' 'D7'};
badeeg{cnt}{4} = {'C5' 'C7' 'D6' 'D7'};
badeeg{cnt}{5} = {'C5' 'C7' 'D6' 'D7'};
badeeg{cnt}{6} = {'C5' 'C7' 'D6' 'D7'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% Both visualHigh blocks are bad, so exclude

cnt = cnt + 1;
fileName{cnt} = 'S19_MOT_20250212';
SID{cnt} = 'subj19';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B5' 'B6' 'B7' 'B8' 'B9' 'D13'};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'A26' 'B23'};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {'A13' 'A26' 'A27' 'A28' 'B23' 'B31'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S20_MOT_20250212';
SID{cnt} = 'subj20';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A25' 'B12' 'B28' 'D2' 'D23'};
badeeg{cnt}{2} = {'A10' 'A28' 'D11' 'D13'};
badeeg{cnt}{3} = {'B24' 'C8' 'C9' 'C10' 'D10'};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {'D23'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
badMOT{cnt} = {};

cnt = cnt + 1;
fileName{cnt} = 'S21_MOT_20250214';
SID{cnt} = 'subj21';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'D1'};
badeeg{cnt}{2} = {'A22'};
badeeg{cnt}{3} = {'D30'};
badeeg{cnt}{4} = {'A14' 'A15' 'A22' 'A29' 'D12'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {'D6' 'D12'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S22_MOT_20250219';
SID{cnt} = 'subj22';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A17' 'B13' 'C8' 'D19'};
badeeg{cnt}{2} = {'A16' 'A17' 'A31' 'B13' 'C7' 'C8' 'C14' 'C15' 'C16' 'C29' 'C30' 'C31'};
badeeg{cnt}{3} = {'A16' 'A17' 'A31' 'B13' 'C7' 'C8' 'C14' 'C15' 'C16' 'C29' 'C30' 'C31'};
badeeg{cnt}{4} = {'A4' 'A12' 'A13' 'A30' 'B13' 'C8' 'C32' 'D7' 'D13'};
badeeg{cnt}{5} = {'A11' 'A13' 'B13' 'C7' 'C32' 'D7'};
badeeg{cnt}{6} = {'A4'  'A11' 'A12' 'A15' 'A30' 'B7' 'B13' 'C8' 'C28' 'C29'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
badMOT{cnt} = {'3' '4' '6'};
% Both visualHigh blocks are bad, so exclude

cnt = cnt + 1;
fileName{cnt} = 'S23_MOT_20250221';
SID{cnt} = 'subj23';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'}; % bad MOT - Block 1 (visualHigh)
badeeg{cnt}{1} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{2} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{3} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32' 'B17'};
badeeg{cnt}{4} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{5} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{6} = {'A10' 'A11' 'A12' 'A29' 'A30' 'A31' 'A32'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% also bad accuracy for repeats, so exclude

cnt = cnt + 1;
fileName{cnt} = 'S24_MOT_20250228';
SID{cnt} = 'subj24';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3'};
badeeg{cnt}{1} = {'A28' 'D13' 'D28'};
badeeg{cnt}{2} = {'A22' 'B26'};
badeeg{cnt}{3} = {'A22' 'A24'};
badeeg{cnt}{4} = {'A11' 'A16' 'A22' 'A24' 'C30'};
badeeg{cnt}{5} = {}; % more than 12 channels bad so excluding
badeeg{cnt}{6} = {'A24'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S25_MOT_20250305';
SID{cnt} = 'subj25';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'}; % bad MOT - Block 2 (visualHigh)
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {'B9' 'C10'};
badeeg{cnt}{3} = {'B9' 'B27' 'D7' 'D13'};
badeeg{cnt}{4} = {'A32' 'B9'};
badeeg{cnt}{5} = {'A32' 'B9'};
badeeg{cnt}{6} = {'A32' 'B27'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S26_MOT_20250305';
SID{cnt} = 'subj26';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'B1'};
badeeg{cnt}{4} = {'A9'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S27_MOT_20250306';
SID{cnt} = 'subj27';
blocksin{cnt} = {'1' '2' '3'};
blocksout{cnt} = {'1' '2' '3'};
badeeg{cnt}{1} = {'A11' 'A12'};
badeeg{cnt}{2} = {'A7' 'A10' 'D29'};
badeeg{cnt}{3} = {'A11' 'A12'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
% terminated experiment half-way through due to sleepy and bad behavioural
% performance, also big curly hair, also excluded only visualLow block, so
% excluded

cnt = cnt + 1;
fileName{cnt} = 'S28_MOT_20250310';
SID{cnt} = 'subj28';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3'};
badeeg{cnt}{1} = {'A7' 'B7'};
badeeg{cnt}{2} = {'A7' 'B7'};
badeeg{cnt}{3} = {'A7' 'B7'};
badeeg{cnt}{4} = {'A7' 'B7'};
badeeg{cnt}{5} = {'A7' 'B7'};
badeeg{cnt}{6} = {'A5' 'A7' 'A12'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% bad repeats, excluded

cnt = cnt + 1;
fileName{cnt} = 'S29_MOT_20250312';
SID{cnt} = 'subj29';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {};
badeeg{cnt}{4} = {'A8'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S30_MOT_20250312';
SID{cnt} = 'subj30';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A30' 'A31' 'A32' 'B10' 'D8' 'D9' 'D21'};
badeeg{cnt}{2} = {'A10' 'A12' 'A13' 'A14' 'A15' 'A30' 'A31' 'A32' 'C12' 'D7' 'D24'};
badeeg{cnt}{3} = {'A10' 'A25' 'A30' 'A31' 'A32' 'C12' 'D7' 'D24' 'D32'};
badeeg{cnt}{4} = {'A30' 'A31' 'A32'};
badeeg{cnt}{5} = {'A30' 'A31' 'A32'};
badeeg{cnt}{6} = {'A10' 'A25' 'A30' 'A31' 'A32' 'C3'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S31_MOT_20250313';
SID{cnt} = 'subj31';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8'};
badeeg{cnt}{2} = {'A11' 'A12' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8'};
badeeg{cnt}{3} = {'A11' 'A12' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8' 'D23'};
badeeg{cnt}{4} = {'A12' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8' 'D23'};
badeeg{cnt}{5} = {'A8' 'A12' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8'};
badeeg{cnt}{6} = {'A11' 'A12' 'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D8' 'D14' 'D31' 'D32'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S32_MOT_20250314';
SID{cnt} = 'subj32';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'C3' 'D19'};
badeeg{cnt}{2} = {'C3' 'D19' 'D28'};
badeeg{cnt}{3} = {'C3' 'D27'};
badeeg{cnt}{4} = {'C3'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S33_MOT_20250319';
SID{cnt} = 'subj33';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'};
badeeg{cnt}{1} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{2} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32' 'D19'};
badeeg{cnt}{3} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{4} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{5} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32'};
badeeg{cnt}{6} = {'A26' 'A27' 'A28' 'A29' 'A30' 'A31' 'A32'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S34_MOT_20250319';
SID{cnt} = 'subj34';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'A11'};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {'A11' 'A12'};
badeeg{cnt}{6} = {'A9' 'A12'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S35_MOT_20250326';
SID{cnt} = 'subj35';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'A5' 'A17' 'A18' 'A30' 'A31' 'A32' 'B12'};
badeeg{cnt}{2} = {'A30' 'A31' 'A32' 'B12'};
badeeg{cnt}{3} = {'A30' 'A31' 'A32' 'B12'};
badeeg{cnt}{4} = {'A30' 'A31' 'A32' 'B12'};
badeeg{cnt}{5} = {'A30' 'A31' 'A32' 'B12'};
badeeg{cnt}{6} = {'A30' 'A31' 'A32' 'B12'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S36_MOT_20250402';
SID{cnt} = 'subj36';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'4' '5' '6'};
badeeg{cnt}{1} = {'B15' 'B16'};
badeeg{cnt}{2} = {'B15' 'B16' 'D13' 'D32'};
badeeg{cnt}{3} = {'D24' 'D32'};
badeeg{cnt}{4} = {'B25' 'D32'};
badeeg{cnt}{5} = {'D32'};
badeeg{cnt}{6} = {'D32'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S37_MOT_20250402';
SID{cnt} = 'subj37';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B32' 'D1' 'D4' 'D11' 'D12' 'D13'}; % bad?
badeeg{cnt}{2} = {'A12' 'C15' 'C16' 'D1'};
badeeg{cnt}{3} = {'D1' 'D11' 'D12' 'D13'};
badeeg{cnt}{4} = {}; % bad?
badeeg{cnt}{5} = {'B2' 'C15' 'C16'};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];
% possibly exclude

cnt = cnt + 1;
fileName{cnt} = 'S38_MOT_20250403';
SID{cnt} = 'subj38';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'C15' 'C16' 'D10' 'D23' 'D24' 'D32'};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {};
badeeg{cnt}{4} = {};
badeeg{cnt}{5} = {'A11' 'C8' 'C9' 'C10' 'C15' 'C16' 'C31' 'D7' 'D24'};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S39_MOT_20250404';
SID{cnt} = 'subj39';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {'B7' 'B8' 'B9' 'D19'};
badeeg{cnt}{2} = {'A13' 'A14' 'A15' 'B6' 'B7' 'B8' 'B9' 'C8' 'C9' 'C10' 'C30' 'C31'};
badeeg{cnt}{3} = {'A23' 'A24' 'A25' 'B6' 'B7' 'B8' 'B9'};
badeeg{cnt}{4} = {'C3'};
badeeg{cnt}{5} = {};
badeeg{cnt}{6} = {};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

cnt = cnt + 1;
fileName{cnt} = 'S40_MOT_20250418';
SID{cnt} = 'subj40';
blocksin{cnt} = {'1' '2' '3' '4' '5' '6'};
blocksout{cnt} = {'1' '2' '3' '4' '5' '6'};
badeeg{cnt}{1} = {};
badeeg{cnt}{2} = {};
badeeg{cnt}{3} = {'A28' 'A31' 'A32'};
badeeg{cnt}{4} = {'A28' 'A31' 'A32'};
badeeg{cnt}{5} = {'A28'};
badeeg{cnt}{6} = {'A28' 'A31' 'A32'};
badcomp{cnt}{1}.EEG = [];
badcomp{cnt}{2}.EEG = [];
badcomp{cnt}{3}.EEG = [];
badcomp{cnt}{4}.EEG = [];
badcomp{cnt}{5}.EEG = [];
badcomp{cnt}{6}.EEG = [];

all_subjects = str2double(extractAfter(SID, 4));
included_subjects = setdiff(all_subjects, excluded_subjects);
