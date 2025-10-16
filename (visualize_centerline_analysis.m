%%Create files for CSA debugging, validation, presentation (visualize_centerline_analysis)
function visualize_centerline_analysis(vertices, faces, x_center, y_center, z_center, ...
 x_smooth, y_smooth, z_smooth, CSA_stats, varargin)
%VISUALIZE_CENTERLINE_ANALYSIS Creates a comprehensive visualization of the centerline analysis
% Shows STL mesh, raw centerline, smoothed centerline, and cross-section slice
% Optionally saves .fig files when stl_info.subject_id and .stl_base_name are provided
% Inputs:
% - vertices, faces: STL mesh data
% - x_center, y_center, z_center: raw centerline coordinates
% - x_smooth, y_smooth, z_smooth: smoothed centerline coordinates
% - CSA_stats: struct with max, mean, median CSA values
% - Optional Name-Value pairs:
% * 'ShowSlice': 'max', 'mean', 'median' - which slice to show (default: 'max')
% * 'MeshAlpha': transparency of mesh (default: 0.2)
% * 'ShowRaw': true/false - show raw centerline (default: true)
% * 'Title': custom title for the figure
% * 'STLInfo': struct with subject_id and stl_base_name (optional)
 %% Parse input parameters
 p = inputParser;
 addParameter(p, 'ShowSlice', 'max', @(x) ismember(lower(x), {'max', 'mean', 'median'}));
 addParameter(p, 'MeshAlpha', 0.2, @(x) isscalar(x) && x >= 0 && x <= 1);
 addParameter(p, 'ShowRaw', true, @islogical);
 addParameter(p, 'Title', 'STL Mesh with Centerline Analysis', @ischar);
 addParameter(p, 'STLInfo', struct(), @isstruct);
 parse(p, varargin{:});
 show_option = lower(p.Results.ShowSlice);
 mesh_alpha = p.Results.MeshAlpha;
 show_raw = p.Results.ShowRaw;
 fig_title = p.Results.Title;
 stl_info = p.Results.STLInfo;
 %% Create figure
 fig_handle = figure('Position', [100, 100, 1200, 800], 'Visible', 'off');
 hold on;
 %% Plot STL surface
 mesh_patch = patch('Faces', faces, 'Vertices', vertices, ...
 'FaceColor', [0.7 0.7 0.9], 'EdgeColor', 'none', ...
 'FaceAlpha', mesh_alpha, 'DisplayName', 'STL Mesh');
 %% Plot raw centerline (if requested)
 if show_raw && ~isempty(x_center)
 raw_line = plot3(x_center, y_center, z_center, 'r-', 'LineWidth', 2, ...
 'DisplayName', 'Raw Centerline');
 end
 %% Plot smoothed centerline
 if ~isempty(x_smooth)
 smooth_line = plot3(x_smooth, y_smooth, z_smooth, 'b-', 'LineWidth', 3, ...
 'DisplayName', 'Smoothed Centerline');
 end
 %% Add cross-section slice if CSA data is available
 if ~isempty(CSA_stats)
 plot_cross_section(vertices, faces, x_smooth, y_smooth, z_smooth, ...
 CSA_stats, show_option);
 end
 %% Format plot
 axis equal;
 xlabel('X (mm)');
 ylabel('Y (mm)');
 zlabel('Z (mm)');
 title(fig_title);
 view(3);
 grid on;
 %% Add lighting
 camlight('headlight');
 lighting gouraud;
 %% Create legend
 legend_entries = {};
 if exist('mesh_patch', 'var'), legend_entries{end+1} = 'STL Mesh'; end
 if show_raw && exist('raw_line', 'var'), legend_entries{end+1} = 'Raw Centerline'; end
 if exist('smooth_line', 'var'), legend_entries{end+1} = 'Smoothed Centerline'; end
 if ~isempty(CSA_stats), legend_entries{end+1} = sprintf('%s CSA Slice', upper(show_option)); end
 if ~isempty(legend_entries)
 legend(legend_entries, 'Location', 'best');
 end
 %% Add text annotation with CSA statistics
 if ~isempty(CSA_stats)
 stats_text = sprintf('CSA Statistics:\nMax: %.2f mm²\nMean: %.2f mm²\nMedian: %.2f mm²', ...
 CSA_stats.max, CSA_stats.mean, CSA_stats.median);
 % Position text in upper right corner
 ax = gca;
 xl = xlim; yl = ylim; zl = zlim;
 text(xl(2), yl(2), zl(2), stats_text, ...
 'FontSize', 10, 'BackgroundColor', 'white', ...
 'EdgeColor', 'black', 'VerticalAlignment', 'top', ...
 'HorizontalAlignment', 'right');
 end
 %% Save or show figure
 if isfield(stl_info, 'subject_id') && isfield(stl_info, 'stl_base_name')
 fig_name = sprintf('%s_%s.fig', stl_info.subject_id, stl_info.stl_base_name);
 fig_dir = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_MODEL\stricked_filter_600';
%%Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_MODEL\Figures
 if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
 savefig(fig_handle, fullfile(fig_dir, fig_name));
 close(fig_handle);
 fprintf('✅ FIG saved to: %s\n', fullfile(fig_dir, fig_name));
 else
 set(fig_handle, 'Visible', 'on');
 end
 hold off;
end
