%% plot_ila_inc_compare.m
% 读取 DDR_AXI_INC 的 ILA CSV（probe0[95:0]，深度 4096），
% 选取同一轮中完整的 512 拍写序列与随后的 512 拍读序列，逐点对比。
%
% 数据规则：wdata/rdata 低 16 位应为 0,1,2,...,511
% 输出：sim/ila_inc_compare.png

clear; clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    scriptDir = pwd;
end
csvFile = fullfile(scriptDir, '..', 'sim', 'ila_capture.csv');
outPng  = fullfile(scriptDir, '..', 'sim', 'ila_inc_compare.png');
if ~isfile(csvFile)
    error('找不到 CSV：%s', csvFile);
end

set(groot, 'defaultAxesFontName', 'Microsoft YaHei');
set(groot, 'defaultTextFontName', 'Microsoft YaHei');
set(groot, 'defaultAxesFontSize', 9);

[T, f] = read_ila_csv(csvFile);
n = height(T);

wSamples = find(f.w_hs);
rSamples = find(f.r_hs);
wdata = f.wdata(wSamples);
rdata = f.rdata(rSamples);

LEN = 512;   % 每轮拍数：32 个突发 x 16 拍

% 找第一段完整的 0..511 写序列
[wStart, wEnd] = find_ramp(wdata, LEN, 1);
% 找写序列之后的完整 0..511 读序列
rSearch = 1;
if wStart > 0
    rSearch = find(rSamples > wSamples(wEnd), 1, 'first');
    if isempty(rSearch)
        rSearch = 1;
    end
end
[rStart, rEnd] = find_ramp(rdata, LEN, rSearch);

if wStart == 0 || rStart == 0
    error('未找到完整的 512 拍写/读递增序列，请检查 ILA 深度或数据规则。');
end

wSeq = double(wdata(wStart:wStart+LEN-1));
rSeq = double(rdata(rStart:rStart+LEN-1));

mismatch = sum(wSeq ~= rSeq);
maxDiff  = max(abs(rSeq - wSeq));

fprintf('CSV: %s\n', csvFile);
fprintf('采样点: %d，窗口 %.2f us\n', n, n/100e6*1e6);
fprintf('calib=%d  done_seen=%d  err_flag=%d  aresetn=%d\n', ...
    any(f.calib), any(f.done_seen), any(f.err_flag), all(f.aresetn));
fprintf('完整写序列: 样本 %d..%d（%d 拍）\n', ...
    wSamples(wStart)-1, wSamples(wEnd)-1, LEN);
fprintf('完整读序列: 样本 %d..%d（%d 拍）\n', ...
    rSamples(rStart)-1, rSamples(rEnd)-1, LEN);
fprintf('同一轮写/读逐点比较: %d 拍，错配 %d 个，最大偏差 %d\n', ...
    LEN, mismatch, maxDiff);
fprintf('写序列范围: 0x%04X..0x%04X；读序列范围: 0x%04X..0x%04X\n', ...
    min(wSeq), max(wSeq), min(rSeq), max(rSeq));

% ---------------- 绘图 ----------------
fig = figure('Color', 'w', 'Position', [100 80 1100 760]);
tiledlayout(2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile;
hold on; grid on;
plot(0:LEN-1, wSeq, 'o-', 'LineWidth', 1.2, 'MarkerSize', 4, ...
    'Color', [0.20 0.45 0.75]);
plot(0:LEN-1, rSeq, 's--', 'LineWidth', 1.0, 'MarkerSize', 5, ...
    'Color', [0.85 0.20 0.20]);
plot([0 LEN-1], [0 LEN-1], 'k:', 'LineWidth', 0.8);
xlabel('拍序号'); ylabel('数据低 16 位');
title(sprintf('同一轮写入 vs 读回：512 拍，错配 %d 个', mismatch));
legend({'写入数据', '读回数据', '理想 y = x'}, 'Location', 'northwest');
xlim([0 LEN-1]); ylim([0 540]);

nexttile;
hold on; grid on;
resid = rSeq - wSeq;
stem(0:LEN-1, resid, 'filled', 'MarkerSize', 4, ...
    'Color', [0.20 0.45 0.75]);
yline(0, 'k--', 'LineWidth', 0.8);
xlabel('拍序号'); ylabel('读回值 - 写入值');
title(sprintf('同一轮读回减写入的残差：%d 拍，最大偏差 %d', LEN, maxDiff));
ylim([-2 2]);
xlim([0 LEN-1]);

set(fig, 'ToolBar', 'none', 'MenuBar', 'none');
axAll = findall(fig, 'Type', 'axes');
for k = 1:numel(axAll)
    try
        axAll(k).Toolbar.Visible = 'off';
    catch
    end
end
drawnow;
exportgraphics(fig, outPng, 'Resolution', 150);
fprintf('图已保存: %s\n', outPng);

% ======================================================================
% 在 vals 中查找一段长度为 len 的 0,1,...,len-1 递增序列
% ======================================================================
function [s, e] = find_ramp(vals, len, startAt)
s = 0; e = 0;
if nargin < 3
    startAt = 1;
end
if numel(vals) < len
    return;
end
expect = (0:len-1)';
for k = startAt:(numel(vals)-len+1)
    if all(vals(k:k+len-1) == expect)
        s = k; e = k + len - 1;
        return;
    end
end
end

% ======================================================================
% 读取并解码 ILA CSV（axi_inc_top 的 96 bit 探针）
% ======================================================================
function [T, f] = read_ila_csv(csvFile)
opts = delimitedTextImportOptions('NumVariables', 4, ...
    'Delimiter', ',', 'DataLines', [3 Inf]);
opts.VariableNames = {'sampleBuf','sampleWin','trigger','probeHex'};
opts.VariableTypes = {'double','double','double','char'};
T = readtable(csvFile, opts);

n = height(T);
hi = zeros(n,1,'uint32');
mid = zeros(n,1,'uint32');
lo = zeros(n,1,'uint32');

for k = 1:n
    s = upper(strtrim(char(T.probeHex(k))));
    s = regexprep(s, '^0X', '');
    if numel(s) < 24
        s = [repmat('0', 1, 24-numel(s)), s];
    end
    hi(k)  = uint32(hex2dec(s(1:8)));
    mid(k) = uint32(hex2dec(s(9:16)));
    lo(k) = uint32(hex2dec(s(17:24)));
end

bits = false(n, 96);
for b = 0:31
    bits(:, b+1)  = logical(bitget(lo,  b+1));
    bits(:, b+33) = logical(bitget(mid, b+1));
    bits(:, b+65) = logical(bitget(hi,  b+1));
end

f = struct();
f.araddr   = double(bitshift(hi, -16));
f.rdata    = double(bitand(hi, uint32(65535)));
f.wdata    = double(bitshift(mid, -16));
f.awaddr   = double(bitand(mid, uint32(65535)));
f.burst_idx = double(bitshift(lo, -27));
f.err_flag = bits(:,27);                     % bit26
f.done_seen = bits(:,26);                    % bit25
f.calib    = bits(:,25);                     % bit24
f.aresetn  = bits(:,24);                     % bit23
f.rlast    = bits(:,23);                     % bit22
f.wlast    = bits(:,22);                     % bit21
f.b_hs     = bits(:,21);                     % bit20
f.r_hs     = bits(:,20);                     % bit19
f.ar_hs    = bits(:,19);                     % bit18
f.aw_hs    = bits(:,18);                     % bit17
f.w_hs     = bits(:,17);                     % bit16
f.rvalid   = bits(:,16);                     % bit15
f.bvalid   = bits(:,15);                     % bit14
f.wvalid   = bits(:,14);                     % bit13
f.awvalid  = bits(:,13);                     % bit12
f.arvalid  = bits(:,12);                     % bit11
f.state    = double(bitshift(lo, -7)) & 15;  % bit10:7
f.beat     = double(bitshift(lo, -3)) & 15;  % bit6:3
end
