function avg = dw_truncate_and_mean(varargin)
% Truncate trials to min across conditions and average across conditions.
% Usage:
%   avg = dw_truncate_and_mean(C1, C2, ...)
% Where each Ck is an array of size [trial x lambda x channel].
%
% Returns:
%   avg : [trial x lambda x channel], truncated to the minimum # of trials
%         across inputs, and averaged across conditions (not trials).

    % Basic checks
    assert(nargin >= 1, 'Provide at least one CV r-array.');
    sz1 = size(varargin{1});
    for k = 1:nargin
        assert(ndims(varargin{k}) == 3, 'Each input must be [trial x lambda x channel].');
        s = size(varargin{k});
        assert(all(s(2:3) == sz1(2:3)), 'Lambda and channel dims must match across conditions.');
    end

    % Find common trial count
    ntrials = cellfun(@(x) size(x,1), varargin);
    mtr     = min(ntrials);

    % Truncate trials and stack on a new 4th dim = condition
    trunc = cellfun(@(x) x(1:mtr,:,:), varargin, 'UniformOutput', false);
    stacked = cat(4, trunc{:});  % [trial x lambda x channel x condition]

    % Average across conditions (dim 4), keep [trial x lambda x channel]
    avg = mean(stacked, 4, 'omitnan');
end
