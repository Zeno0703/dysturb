clear; clc; close all;

%% --- Configuration ---
DB_PATH = '../data/database.json';
FULL_SUITE_SIZES = containers.Map( ...
    {'JSemVer', 'Joda-Money', 'Joda-Beans', 'Joda-Convert', 'Commons-CLI', 'Commons-CSV', 'Commons-Validator'}, ...
    {334, 1495, 1226, 198, 977, 923, 992} ...
);
SAVE_FIGS = false;
BASE_DIR = '../';
OUT_DIR = fullfile(BASE_DIR, 'analysis_results');

if SAVE_FIGS && ~exist(OUT_DIR, 'dir')
    mkdir(OUT_DIR);
end

C_CLEAN   = [0.45 0.75 0.45];
C_DIRTY   = [0.95 0.80 0.25];
C_SURVIVE = [0.85 0.35 0.35];
C_UNHIT   = [0.72 0.72 0.72];
C_TIMEOUT = [0.55 0.35 0.65];
C_UNREACH = [0.55 0.65 0.75];
OUTCOME_COLORS = [C_CLEAN; C_DIRTY; C_SURVIVE; C_UNHIT; C_TIMEOUT];
OUTCOME_LABELS = {'Clean Kill','Dirty Kill','Survived','Un-hit','Timed Out'};
OUTCOME_ORDER  = {'Clean Kill','Dirty Kill','Survived','Un-hit','Timed Out'};

set(0,'DefaultAxesFontName','Helvetica','DefaultAxesFontSize',12);
set(0,'DefaultTextFontName','Helvetica','DefaultTextFontSize',12);

FIG_W = 1240; FIG_H = 440;
SQ_SIZE = 600;
SQ_HEIGHT = 650;
SQ_WIDTH = 400;
WIDE_W = 950;
EXTRA_WIDE_W = 1200;

%% --- Load & Parse Database ---
fprintf('Loading %s ...\n', DB_PATH);
raw = jsondecode(fileread(DB_PATH));

probes = raw.probes;
test_execs = raw.test_executions;

probe_projects = {probes.project};
probe_outcomes_raw = {probes.probe_outcome};
probe_timed_out = [probes.timed_out];

for ii = 1:numel(probe_outcomes_raw)
    if probe_timed_out(ii)
        probe_outcomes_raw{ii} = 'Timed Out';
    end
end
probe_outcomes = probe_outcomes_raw;

probe_operators = {probes.operator};
probe_hits = [probes.total_hits];
probe_unique_hits = [probes.unique_tests_hit];

projects = unique(probe_projects, 'stable');
nP = numel(projects);
proj_cmap = lines(nP);

short_projects = cell(size(projects));
for i = 1:nP
    short_projects{i} = strrep(projects{i}, 'Commons-', 'C-');
    short_projects{i} = strrep(short_projects{i}, 'Joda-', 'J-');
end

%% --- Figure 1: Probe outcome per project + aggregated ---
fprintf('Generating Fig 1...\n');
[pct1, abs1, tot1] = outcome_matrix(probe_projects, probe_outcomes, projects, OUTCOME_ORDER);

agg_abs = sum(abs1,1);
agg_tot = sum(agg_abs);
agg_pct = agg_abs / agg_tot * 100;

pct_f1  = [pct1; agg_pct];
tot_f1  = [tot1; agg_tot];
labs_f1 = [projects, {'All Projects'}];

fig1 = figure('Position',[100 100 FIG_W FIG_H], 'Color','w');
ax1  = axes(fig1);

draw_stacked(ax1, pct_f1, tot_f1, labs_f1, OUTCOME_COLORS, OUTCOME_LABELS, 5);

xline(ax1, nP+0.5, '--', 'Color',[0.6 0.6 0.6], 'LineWidth',1.2, 'Alpha',0.6, 'HandleVisibility','off');

h = findobj(ax1, 'Type', 'bar');
h = flipud(h);
new_order  = [h(1:end)];
new_labels = [OUTCOME_LABELS(1:end)];
legend(ax1, new_order, new_labels, 'Location', 'southoutside', 'NumColumns', 5, 'Box', 'off');

ax1.Title.String = 'Probe Outcome Distribution';
ax1.Title.FontWeight = 'bold';

if SAVE_FIGS, save_fig(fig1, OUT_DIR, 'fig1_outcome_per_project'); end

%% --- Figure 3: Probe outcome by operator type aggregated ---
fprintf('Generating Fig 3...\n');
exec_mask = ~strcmp(probe_outcomes,'Un-hit') & ~strcmp(probe_outcomes,'Timed Out');
all_ops = sort(unique(probe_operators(exec_mask)));
nOps = numel(all_ops);

[pct2, ~, tot2] = outcome_matrix(probe_operators(exec_mask), probe_outcomes(exec_mask), all_ops, OUTCOME_ORDER);

[~, si2] = sort(pct2(:,1),'descend');
pct2 = pct2(si2,:);
tot2 = tot2(si2);
ops2 = all_ops(si2);

fig3 = figure('Position',[100 100 FIG_W FIG_H], 'Color','w');
ax3  = axes(fig3);

draw_stacked(ax3, pct2(:,1:3), tot2, ops2, OUTCOME_COLORS(1:3,:), OUTCOME_LABELS(1:3), 5);

legend(ax3, OUTCOME_LABELS(1:3), 'Location','southoutside', 'Orientation','horizontal', 'Box','off');

ax3.Title.String = 'Probe Outcome by Operator Type (Aggregated)';
ax3.Title.FontWeight = 'bold';

if SAVE_FIGS, save_fig(fig3, OUT_DIR, 'fig3_outcome_by_operator'); end

%% --- Figure 4: Unique probes vs total hits ---
fprintf('Generating Fig 4...\n');
n_unique = zeros(nP,1);
n_hits = zeros(nP,1);

for i = 1:nP
    mask = strcmp(probe_projects, projects{i});
    n_unique(i) = sum(mask);
    n_hits(i) = sum(probe_hits(mask));
end

n_unique_all = [n_unique; mean(n_unique)];
n_hits_all = [n_hits; mean(n_hits)];
labs4 = [short_projects, {'Avg (All)'}];
nBars4 = nP + 1;

fig4a = figure('Position',[100 100 FIG_W 380], 'Color','w');
ax4a  = axes(fig4a);

b4a = bar(ax4a, [n_unique_all, n_hits_all], 'grouped', 'BarWidth', 0.85);
b4a(1).FaceColor = [0.40 0.62 0.82]; b4a(1).EdgeColor = 'none';
b4a(2).FaceColor = [0.85 0.55 0.35]; b4a(2).EdgeColor = 'none';

xline(ax4a, nP+0.5, '--', 'Color',[0.6 0.6 0.6], 'LineWidth',1.2, 'Alpha',0.6);

ax4a.XTick = 1:nBars4;
ax4a.XTickLabel = labs4;
ax4a.XTickLabelRotation = 25;
ax4a.Box = 'off';
ax4a.YGrid = 'on';
ax4a.GridAlpha = 0.15;
legend(ax4a, {'Unique probes','Total hits'}, 'Location','northwest','Box','off');

ax4a.Title.String = 'Unique Probe Counts vs. Total Test Hits';
ax4a.Title.FontWeight = 'bold';
ax4a.Title.Units = 'normalized';
ax4a.Title.Position(2) = 1.02;

bw4 = 0.85/4;
yc4 = ax4a.YLim(2);
shift_x = 0.10;
shift_y = 0.005;

for i = 1:nBars4
    ratio = n_hits_all(i) / max(n_unique_all(i),1);

    text(ax4a, (i+bw4*1.1) - shift_x, n_hits_all(i) + yc4*(0.025 + shift_y), ...
        sprintf('×%.1f',ratio), 'HorizontalAlignment','center', ...
        'FontSize',12, 'Color',[0.55 0.22 0.05], 'FontWeight','bold');

    text(ax4a, (i-bw4*1.1) + 0.05, n_unique_all(i) + yc4*(0.025 + shift_y), ...
        sprintf('%d',round(n_unique_all(i))), 'HorizontalAlignment','center', ...
        'FontSize',12, 'Color',[0.18 0.34 0.54]);
end

if SAVE_FIGS, save_fig(fig4a, OUT_DIR, 'fig4_hits_vs_probes'); end

%% --- Figure 6b: Hit-count rank scatter ---
fprintf('Generating Fig 6b...\n');
SCATTER_OUTCOME_ORDER  = {'Clean Kill','Dirty Kill','Survived'};
SCATTER_OUTCOME_LABELS = {'Clean Kill','Dirty Kill','Survived'};
scatter_oc_colors = {C_CLEAN, C_DIRTY, C_SURVIVE};

target_projects = {'JSemVer', 'Joda-Money', 'Commons-CSV'};
nT = numel(target_projects);

fig6b = figure('Position',[100 100 nT*390 280], 'Color','w');
t6b = tiledlayout(fig6b, 1, nT, 'TileSpacing', 'compact', 'Padding', 'compact');
last_ax6b = [];

for i = 1:nT
    proj_name = target_projects{i};
    mask = strcmp(probe_projects, proj_name);

    h_proj = probe_hits(mask);
    out_proj = probe_outcomes(mask);

    keep = strcmp(out_proj,'Clean Kill') | strcmp(out_proj,'Dirty Kill') | strcmp(out_proj,'Survived');
    h_proj = h_proj(keep);
    out_proj = out_proj(keep);

    [h_sorted, sort_idx] = sort(h_proj, 'descend');
    out_sorted = out_proj(sort_idx);
    ranks = 1:numel(h_sorted);

    ax6b = nexttile(t6b);
    hold(ax6b,'on');

    for k = 1:numel(SCATTER_OUTCOME_ORDER)
        sel = strcmp(out_sorted, SCATTER_OUTCOME_ORDER{k});
        if any(sel)
            scatter(ax6b, ranks(sel), h_sorted(sel)+0.5, 14, scatter_oc_colors{k}, 'filled', 'MarkerFaceAlpha',0.60, 'DisplayName', SCATTER_OUTCOME_LABELS{k});
        end
    end

    yline(ax6b, 1.5, ':', 'Color',[0.55 0.55 0.55], 'LineWidth',1.1, 'HandleVisibility','off');

    ax6b.YScale = 'log';
    ax6b.Title.String = proj_name;
    ax6b.Title.FontWeight = 'bold';
    ax6b.Title.Units = 'normalized'; ax6b.Title.Position(2) = 1.02;
    ax6b.Box = 'off';
    ax6b.YGrid = 'on'; ax6b.XGrid = 'on';

    n_shown = numel(h_sorted);
    text(ax6b, max(n_shown*0.03,1), max(h_sorted)*0.35, sprintf('n=%d shown', n_shown), 'HorizontalAlignment','left','FontSize',9,'Color',[0.4 0.4 0.4]);

    hold(ax6b,'off');
    last_ax6b = ax6b;
end

legend(last_ax6b, 'Location','northeast','Box','off');
title(t6b, {'Probe Hit-Count Rank per Outcome', ''}, 'FontWeight','bold');

if SAVE_FIGS, save_fig(fig6b, OUT_DIR, 'fig6b_rank_scatter_selected'); end

%% --- Figure 8: Test execution efficiency ---
fprintf('Generating Fig 8...\n');
suite_sizes = zeros(nP,1);
mean_tests = zeros(nP,1);
median_tests = zeros(nP,1);

for i = 1:nP
    mask = strcmp(probe_projects, projects{i});
    if isKey(FULL_SUITE_SIZES, projects{i}) && FULL_SUITE_SIZES(projects{i}) > 0
        suite_sizes(i) = FULL_SUITE_SIZES(projects{i});
    else
        suite_sizes(i) = max(probe_unique_hits(mask));
    end

    hits_proj = probe_unique_hits(mask);
    executed = hits_proj(hits_proj > 0);

    if isempty(executed)
        mean_tests(i) = 0; median_tests(i) = 0;
    else
        mean_tests(i) = mean(executed); median_tests(i) = median(executed);
    end
end

suite_all = [suite_sizes; mean(suite_sizes)];
mean_all = [mean_tests; mean(mean_tests)];
median_all = [median_tests; mean(median_tests)];

fig8a = figure('Position',[100 100 FIG_W 380], 'Color','w');
ax8a = axes(fig8a);

b8a = bar(ax8a, [suite_all, mean_all, median_all], 'grouped', 'BarWidth', 0.85);
b8a(1).FaceColor = [0.40 0.62 0.82]; b8a(1).EdgeColor = 'none';
b8a(2).FaceColor = [0.85 0.55 0.35]; b8a(2).EdgeColor = 'none';
b8a(3).FaceColor = [0.95 0.80 0.25]; b8a(3).EdgeColor = 'none';

xline(ax8a, nP+0.5, '--', 'Color',[0.6 0.6 0.6], 'LineWidth',1.2, 'Alpha',0.6);

ax8a.XTick = 1:nBars4;
ax8a.XTickLabel = labs4;
ax8a.XTickLabelRotation = 25;
ax8a.Title.String = 'Test Execution Efficiency';
ax8a.Title.FontWeight = 'bold';
ax8a.Title.Units = 'normalized'; ax8a.Title.Position(2) = 1.02;
ax8a.Box = 'off';
ax8a.YGrid = 'on';

legend(ax8a, {'Full suite', 'Mean tests/probe', 'Median tests/probe'}, 'Location','northeast','Box','off');

bw8 = 0.85 / 4;
yc8 = ax8a.YLim(2);
shift_x = 0.00;
shift_y = 0.015;

for i = 1:nBars4
    if suite_all(i) > 0
        saved_pct = (1 - mean_all(i)/max(suite_all(i),1)) * 100;
        text(ax8a, (i - bw8*1.1) - shift_x, suite_all(i) + yc8*(0.02 + shift_y), ...
            sprintf('%.0f%%%c', saved_pct, 8595), 'HorizontalAlignment','center', ...
            'FontSize',12, 'Color',[0.18 0.34 0.54], 'FontWeight','bold');
    end

    text(ax8a, i - shift_x, mean_all(i) + yc8*(0.02 + shift_y), ...
        sprintf('%.0f', mean_all(i)), 'HorizontalAlignment','center', ...
        'FontSize',12, 'Color',[0.50 0.28 0.10]);

    text(ax8a, (i + bw8*1.1) - shift_x, median_all(i) + yc8*(0.02 + shift_y), ...
        sprintf('%.0f', median_all(i)), 'HorizontalAlignment','center', ...
        'FontSize',12, 'Color',[0.55 0.48 0.05]);
end

if SAVE_FIGS, save_fig(fig8a, OUT_DIR, 'fig8_test_efficiency'); end

%% --- Figure 10: Probe outcome by unique-tests-hit threshold ---
fprintf('Generating Fig 10...\n');
bins_9 = {1, [2 5], [6 15], 16};
bin_labels_9 = {'Exactly 1 test','2–5 tests','6–15 tests','16+ tests'};
nBins_9 = numel(bins_9);

exec_mask_9 = ~strcmp(probe_outcomes,'Un-hit') & ~strcmp(probe_outcomes,'Timed Out');
pct_9 = zeros(nBins_9, numel(OUTCOME_ORDER));
tot_9 = zeros(nBins_9, 1);

for b = 1:nBins_9
    bd = bins_9{b};
    if numel(bd)==1 && b<nBins_9
        in_bin = probe_unique_hits == bd(1);
    elseif numel(bd)==2
        in_bin = probe_unique_hits >= bd(1) & probe_unique_hits <= bd(2);
    else
        in_bin = probe_unique_hits >= bd(1);
    end
    in_bin = in_bin & exec_mask_9;
    tot_9(b) = sum(in_bin);

    for k = 1:numel(OUTCOME_ORDER)
        pct_9(b,k) = sum(in_bin & strcmp(probe_outcomes,OUTCOME_ORDER{k})) / max(tot_9(b),1) * 100;
    end
end

ck_proj_9 = NaN(nP, nBins_9);

for i = 1:nP
    pm = strcmp(probe_projects, projects{i}) & exec_mask_9;
    for b = 1:nBins_9
        bd = bins_9{b};
        if numel(bd)==1 && b<nBins_9
            in_bin = probe_unique_hits == bd(1);
        elseif numel(bd)==2
            in_bin = probe_unique_hits >= bd(1) & probe_unique_hits <= bd(2);
        else
            in_bin = probe_unique_hits >= bd(1);
        end
        in_bin = in_bin & pm;

        if sum(in_bin) < 3, continue; end
        ck_proj_9(i,b) = sum(in_bin & strcmp(probe_outcomes,'Clean Kill')) / sum(in_bin) * 100;
    end
end

fig10 = figure('Position',[100 100 FIG_W FIG_H], 'Color','w');

ax10L = subplot(1,2,1);
draw_stacked(ax10L, pct_9(:,1:3), tot_9, bin_labels_9, OUTCOME_COLORS(1:3,:), OUTCOME_LABELS(1:3), 5);
legend(ax10L, OUTCOME_LABELS(1:3), 'Location','southoutside', 'Orientation','horizontal', 'Box','off');
ax10L.Title.String = 'Outcome by Coverage Depth';
ax10L.Title.FontWeight = 'bold';
ax10L.XTickLabelRotation = 12;

ax10R = subplot(1,2,2);
b10R = bar(ax10R, ck_proj_9', 'grouped', 'BarWidth',0.8);

for i = 1:nP
    b10R(i).FaceColor = proj_cmap(i,:);
    b10R(i).EdgeColor = 'none';
    b10R(i).FaceAlpha = 0.88;
end

agg_ck_9 = pct_9(:,1);
hold(ax10R,'on');
plot(ax10R, 1:nBins_9, agg_ck_9, 'k--o', 'LineWidth',2.5, 'MarkerSize',7, 'MarkerFaceColor','k', 'DisplayName','All Projects avg');
hold(ax10R,'off');

ax10R.XTick = 1:nBins_9;
ax10R.XTickLabel = bin_labels_9;
ax10R.XTickLabelRotation = 12;
ax10R.YLim = [0 100];
ax10R.Title.String = 'Clean Kill Rate per Project';
ax10R.Title.FontWeight = 'bold';
ax10R.Box = 'off';
ax10R.YGrid = 'on'; ax10R.XGrid = 'on'; ax10R.GridAlpha = 0.14;

legend(ax10R, [short_projects, {'All Projects avg'}], 'Location','southoutside', 'NumColumns', 4, 'Box','off');
sgtitle(fig10, 'Probe Outcome by Number of Tests Hitting It', 'FontWeight','bold','FontSize',13);

if SAVE_FIGS, save_fig(fig10, OUT_DIR, 'fig10_outcome_by_coverage_depth'); end

fprintf('\nDone. All figures generated successfully.\n');

%% --- Helper Functions ---
function save_fig(fig, out_dir, name)
    pdf_name = fullfile(out_dir, [name '.pdf']);
    exportgraphics(fig, pdf_name, 'ContentType', 'vector', 'BackgroundColor', 'none');
end

function [pct, abs_c, totals] = outcome_matrix(group_var, outcomes, group_list, order)
    nG = numel(group_list);
    nK = numel(order);
    abs_c = zeros(nG, nK);
    for i = 1:nG
        mask = strcmp(group_var, group_list{i});
        for k = 1:nK
            abs_c(i,k) = sum(strcmp(outcomes(mask), order{k}));
        end
    end
    totals = sum(abs_c, 2);
    pct = abs_c ./ max(totals,1) * 100;
end

function draw_stacked(ax, pct, totals, x_labels, colors, leg_labels, min_pct)
    nG = size(pct,1);
    nK = size(colors,1);
    b = bar(ax, pct, 'stacked', 'BarWidth', 0.6);

    for k = 1:nK
        b(k).FaceColor = colors(k,:);
        b(k).EdgeColor = 'none';
    end

    ax.XTick = 1:nG;
    ax.XTickLabel = x_labels;
    ax.XTickLabelRotation = 20;
    ax.YLim = [0 118];
    ax.Box = 'off';
    ax.YGrid = 'on';
    ax.GridAlpha = 0.15;

    for i = 1:nG
        text(ax, i, 101 + 118*0.025, sprintf('n=%d', totals(i)), ...
            'HorizontalAlignment','center','FontSize',9, 'Color',[0.25 0.25 0.25],'FontWeight','bold');
    end

    vertical_pad = 7;
    for k = 1:nK
        for i = 1:nG
            val = pct(i,k);
            if val >= max(min_pct, vertical_pad)
                base = sum(pct(i,1:k-1));
                yPos = base + val/2;
                text(ax, i, yPos, sprintf('%.0f%%', val), ...
                    'HorizontalAlignment','center', ...
                    'VerticalAlignment', 'middle', ...
                    'FontSize', 12, ...
                    'Color', 'w', ...
                    'FontWeight', 'bold', ...
                    'Clipping', 'on');
            end
        end
    end
end