Visualization helper code (plot_cross_section.m)
function plot_cross_section(vertices, faces, x_smooth, y_smooth, z_smooth, CSA_stats, show_option)
 % Uses saved slice info to plot the correct cross-section
 % Get slice index to use
 switch lower(show_option)
 case 'max'
 idx_show = CSA_stats.max_index;
 case 'mean'
 [~, idx_show] = min(abs(CSA_stats.CSA_slices - CSA_stats.mean));
 case 'median'
 [~, idx_show] = min(abs(CSA_stats.CSA_slices - CSA_stats.median));
 otherwise
 warning('Unknown slice display option: %s', show_option);
 return;
 end
 % Bounds check
 if idx_show > size(CSA_stats.slice_points, 1) || ...
 idx_show > size(CSA_stats.slice_vectors, 1)
 warning('CSA slice index out of bounds.');
 return;
 end
 % Extract slice position and normal vector
 pt = CSA_stats.slice_points(idx_show, :);
 vec = CSA_stats.slice_vectors(idx_show, :);
 % Build slicing plane
 temp = null(vec);
 slicing_plane = [pt; temp(:,1)'; temp(:,2)'];
 xsec_pts = XsecByPlane(vertices, faces, slicing_plane);
% Plot result if valid
if ~isempty(xsec_pts) && size(xsec_pts,1) >= 3
 plot3(xsec_pts(:,1), xsec_pts(:,2), xsec_pts(:,3), 'o-', ...
 'Color', [1, 0.5, 0], ... % Line color = orange
 'MarkerEdgeColor', [1, 0.5, 0], ...
 'MarkerFaceColor', [1, 0.5, 0], ...
 'LineWidth', 0.5, ...
 'MarkerSize', 4, ...
 'DisplayName', sprintf('%s CSA Slice', upper(show_option)), ...
 'Tag', 'CSA_Slice');
 plot3(pt(1), pt(2), pt(3), 'ko', 'MarkerSize', 8, 'MarkerFaceColor', 'yellow', ...
 'DisplayName', 'Slice Center');
else
 warning('Failed to extract CSA slice points.');
end
show_all_slices = true; % ✅ Toggle to false to disable
if isfield(CSA_stats, 'slice_points') && isfield(CSA_stats, 'slice_vectors')
 plot_all_slices_on_mesh(vertices, faces, ...
 CSA_stats.slice_points, CSA_stats.slice_vectors, show_all_slices);
end
function plot_all_slices_on_mesh(vertices, faces, slice_points, slice_vectors, show_flag)
%PLOT_ALL_SLICES_ON_MESH Shows all slice planes as wireframe circles
% Inputs:
% - vertices, faces: STL mesh data
% - slice_points: Nx3 list of 1mm-sampled centerline points
% - slice_vectors: Nx3 list of tangent vectors (normal to slicing plane)
% - show_flag: true/false to enable/disable drawing
 if ~show_flag
 return;
 end
 hold on;
 n_slices = size(slice_points, 1);
 radius = 3; % Circle radius (adjust as needed)
 n_segments = 30; % Smoothness of circle
 theta = linspace(0, 2*pi, n_segments);
 circle_xy = [cos(theta)', sin(theta)'];
 for i = 1:min(n_slices, size(slice_vectors,1))
 % Get plane normal and center point
 n = slice_vectors(i, :);
 p0 = slice_points(i, :);
 % Build orthonormal basis using null space
 basis = null(n); % Two orthogonal vectors in plane
 if size(basis,2) < 2
 continue; % Skip degenerate cases
 end
 % Construct circle in 3D space
 circle_pts = p0 + radius * (circle_xy(:,1) * basis(:,1)' + ...
 circle_xy(:,2) * basis(:,2)');
 % Plot circle
 plot3(circle_pts(:,1), circle_pts(:,2), circle_pts(:,3), 'g-', ...
 'LineWidth', 1, 'Color', [0 0.7 0]);
 end
 hold off;
end
end
