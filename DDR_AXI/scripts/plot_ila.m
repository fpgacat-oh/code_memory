%% plot_ila.m
% 读取 Vivado ILA 导出的 CSV（DDR_AXI 分支，probe0[95:0]），解码 AXI 信号并绘图。
% 运行：matlab -batch "run('scripts/plot_ila.m')"
% 输出：sim/ila_overview.png、sim/ila_bursts.png

clear; clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    scriptDir = pwd;
end
csvFile = fullfile(scriptDir, '..', 'sim', 'ila_capture.csv');
outDir  = fullfile(scriptDir, '..', 'sim');
if ~isfile(csvFile)
    error('找不到 CSV：%s', csvFile);
end

% 中文字体（Windows 自带；若系统没有该字体会自动回退）
set(groot, 'defaultAxesFontName', 'Microsoft YaHei');
set(groot, 'defaultTextFontName', 'Microsoft YaHei');
set(groot, 'defaultAxesFontSize', 9);

fs = 100e6;                       % ILA 采样时钟 = ui_clk = 100 MHz
[T, f] = read_ila_csv(csvFile);
n = height(T);
t = double(T.sampleBuf) / fs * 1e6;   % 时间轴，单位 us

% ---------------- 控制台摘要 ----------------
fprintf('CSV: %s\n', csvFile);
fprintf('样本数: %d，窗口 %.2f us @ %.0f MHz\n', n, n/fs*1e6, fs/1e6);
fprintf('calib=%d  mmcm_locked=%d  aresetn=%d  rst=%d\n', ...
    any(f.calib), any(f.mmcm_locked), all(f.aresetn), any(f.rst));
fprintf('错误标志: cmd_err=%d  data_msmatch_err=%d  write_err=%d  read_err=%d  tg_compare_error=%d\n', ...
    any(f.cmd_err), any(f.data_err), any(f.write_err), any(f.read_err), any(f.err));
fprintf('握手次数: AW=%d  W=%d  B=%d  AR=%d  R=%d\n', ...
    nnz(f.aw_hs), nnz(f.w_hs), nnz(f.b_hs), nnz(f.ar_hs), nnz(f.r_hs));
fprintf('WLAST=%d  RLAST=%d\n', nnz(f.wlast & f.w_hs), nnz(f.rlast & f.r_hs));

% ---------------- 图 1：通道级波形 ----------------
fig1 = figure('Color', 'w', 'Position', [80 60 1200 900]);
tiledlayout(4, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

% (a) 写通道
nexttile;
hold on; grid on;
plot(t, double(f.wvalid) + 3, 'LineWidth', 1.0);
plot(t, double(f.wready) + 2, 'LineWidth', 1.0);
plot(t, double(f.w_hs)   + 1, 'LineWidth', 1.0);
plot(t, double(f.wlast),      'LineWidth', 1.0);
plot(t(f.b_hs), 4*ones(nnz(f.b_hs),1), 'v', 'MarkerSize', 5, 'LineWidth', 1.0);
ylim([-0.25 4.6]); yticks(0:4);
yticklabels({'WLAST','W\_HS','WREADY','WVALID','B\_HS'});
xlim([0 t(end)]);
title('写通道：WVALID / WREADY / W\_HS / WLAST 与 B 响应');
ylabel('电平 / 事件');

% (b) 读通道
nexttile;
hold on; grid on;
plot(t, double(f.rvalid) + 3, 'LineWidth', 1.0);
plot(t, double(f.rready) + 2, 'LineWidth', 1.0);
plot(t, double(f.r_hs)   + 1, 'LineWidth', 1.0);
plot(t, double(f.rlast),      'LineWidth', 1.0);
plot(t(f.ar_hs), 4*ones(nnz(f.ar_hs),1), '^', 'MarkerSize', 5, 'LineWidth', 1.0);
ylim([-0.25 4.6]); yticks(0:4);
yticklabels({'RLAST','R\_HS','RREADY','RVALID','AR\_HS'});
xlim([0 t(end)]);
title('读通道：RVALID / RREADY / R\_HS / RLAST 与 AR 响应');
ylabel('电平 / 事件');

% (c) 地址
nexttile;
hold on; grid on;
stem(t(f.aw_hs), f.awaddr(f.aw_hs), 'filled', 'MarkerSize', 5, 'LineWidth', 1.0);
stem(t(f.ar_hs), f.araddr(f.ar_hs), 'filled', 'MarkerSize', 6, 'LineWidth', 1.0);
xlim([0 t(end)]); ylim([0 65535]);
title('AW / AR 地址（字节地址低 16 位）');
ylabel('地址低 16 位');
legend({'AW 地址','AR 地址'}, 'Location', 'best');

% (d) 数据
nexttile;
hold on; grid on;
plot(t(f.w_hs), f.wdata(f.w_hs), '.', 'MarkerSize', 5);
plot(t(f.r_hs), f.rdata(f.r_hs), '.', 'MarkerSize', 7);
xlim([0 t(end)]); ylim([0 65535]);
title('W / R 数据（低 16 位，PRBS 激励）');
ylabel('数据低 16 位');
xlabel('时间 (\mus)');
legend({'W 数据','R 数据'}, 'Location', 'best');
text(0.4, 58500, '前 7 个突发：固定图案 0x5A5A\_A5A5（低 16 位 = 0xA5A5）', 'FontSize', 8.5);
text(0.4, 54500, '第 8 个突发起：PRBS 图案（低 16 位随拍变化）', 'FontSize', 8.5);

finish_figure(fig1);
exportgraphics(fig1, fullfile(outDir, 'ila_overview.png'), 'Resolution', 150);

% ---------------- 图 2：突发级统计 ----------------
wlastIdx = find(f.w_hs & f.wlast);
nBurst = numel(wlastIdx);
beats = zeros(nBurst,1);
bIdx = nan(nBurst,1);
bLat = nan(nBurst,1);
prev = 0;
for k = 1:nBurst
    idx = wlastIdx(k);
    beats(k) = sum(f.w_hs(prev+1:idx));
    nb = find(f.b_hs(idx+1:end), 1, 'first');
    if ~isempty(nb)
        bIdx(k) = idx + nb;
        bLat(k) = nb;
    end
    prev = idx;
end

fig2 = figure('Color', 'w', 'Position', [120 100 1100 760]);
tiledlayout(2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile;
hold on; grid on;
hW = gobjects(1);
for k = 1:nBurst
    startIdx = 1;
    if k > 1
        startIdx = wlastIdx(k-1) + 1;
    end
    h = plot([startIdx wlastIdx(k)], [k k], 'LineWidth', 6, 'Color', [0.20 0.45 0.75]);
    if k == 1
        hW = h;
    end
    text(wlastIdx(k) + 8, k, sprintf('%d 拍', beats(k)), ...
        'FontSize', 9, 'VerticalAlignment', 'middle');
end
hB = plot(bIdx, 1:nBurst, 'o', 'MarkerSize', 6, 'LineWidth', 1.2, 'Color', [0.85 0.20 0.20]);
xlim([0 n]); ylim([0 nBurst+1]);
xlabel('采样点'); ylabel('写突发序号');
title('写突发区间与 B 响应（每段宽度 = W 拍数；B 恒在 WLAST 后 2 拍）');
legend([hW hB], {'W 握手区间','B 响应'}, 'Location', 'best');

nexttile;
counts = [nnz(f.aw_hs), nnz(f.w_hs), nnz(f.b_hs), nnz(f.ar_hs), nnz(f.r_hs)];
bar(counts, 'FaceColor', [0.20 0.45 0.75]);
set(gca, 'YScale', 'log');
ylim([1 3000]);
xticklabels({'AW','W','B','AR','R'});
ylabel('次数（对数坐标）');
title('采样窗口内 AXI 五通道握手次数');
grid on;
for k = 1:numel(counts)
    text(k, counts(k)*1.15, sprintf('%d', counts(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end

finish_figure(fig2);
exportgraphics(fig2, fullfile(outDir, 'ila_bursts.png'), 'Resolution', 150);

fprintf('突发拍数: %s\n', mat2str(beats'));
fprintf('B 相对 WLAST 的延迟: %s\n', mat2str(bLat'));
fprintf('图已保存:\n  %s\n  %s\n', ...
    fullfile(outDir,'ila_overview.png'), fullfile(outDir,'ila_bursts.png'));

% ======================================================================
% 关闭坐标区工具栏，避免 exportgraphics 把工具栏图标画进图片
% ======================================================================
function finish_figure(fig)
set(fig, 'ToolBar', 'none', 'MenuBar', 'none');
axAll = findall(fig, 'Type', 'axes');
for k = 1:numel(axAll)
    try
        axAll(k).Toolbar.Visible = 'off';
    catch
    end
end
drawnow;
end

% ======================================================================
% 读取并解码 ILA CSV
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
f.calib    = bits(:,1);
f.err      = bits(:,2);
f.test_cmptd = bits(:,3);
f.awvalid  = bits(:,4);
f.awready  = bits(:,5);
f.aw_hs    = bits(:,6);
f.wvalid   = bits(:,7);
f.wready   = bits(:,8);
f.w_hs     = bits(:,9);
f.bvalid   = bits(:,10);
f.bready   = bits(:,11);
f.b_hs     = bits(:,12);
f.arvalid  = bits(:,13);
f.arready  = bits(:,14);
f.ar_hs    = bits(:,15);
f.rvalid   = bits(:,16);
f.rready   = bits(:,17);
f.r_hs     = bits(:,18);
f.wlast    = bits(:,19);
f.rlast    = bits(:,20);
f.cmd_err  = bits(:,21);
f.data_err = bits(:,22);
f.write_err= bits(:,23);
f.read_err = bits(:,24);
f.mmcm_locked = bits(:,25);
f.rst      = bits(:,26);
f.aresetn  = bits(:,27);
end
