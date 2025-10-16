Save visualizations to Disk for use later (export_max_CSA_slice_as_disk.m)
function export_max_CSA_slice_as_disk(CSA_stats, scale_factor, output_path, subject_id, stl_name)
%EXPORT_MAX_CSA_SLICE_AS_DISK Export the max CSA as a flat STL disk for visualization
% Inputs:
% - CSA_stats: struct with .slice_points, .slice_vectors, .max_index
% - scale_factor: optional expansion multiplier (e.g., 1.1)
% - output_path: optional, full path to save file
% - subject_id, stl_name: optional, for structured filename
 if nargin < 2 || isempty(scale_factor)
 scale_factor = 1.1;
 end
 % Decide output directory
 if nargin >= 5 && ~isempty(subject_id) && ~isempty(stl_name)
 filename = sprintf('%s_%s_maxCSA_disk.stl', subject_id, stl_name);
 base_dir = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_MODEL';
 else
 filename = 'test_maxCSA_disk.stl';
 base_dir = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_MODEL\Test outputs';
 end
 if nargin < 3 || isempty(output_path)
 output_path = fullfile(base_dir, filename);
 end
 if ~exist(base_dir, 'dir')
 mkdir(base_dir);
 end
 % Extract location and orientation
 idx = CSA_stats.max_index;
 center = CSA_stats.slice_points(idx, :);
 normal = CSA_stats.slice_vectors(idx, :);
 % Create a circular disk
 raw_radius = sqrt(CSA_stats.max / pi);
 radius = raw_radius * scale_factor;
 num_points = 50;
 theta = linspace(0, 2*pi, num_points);
 circle_2d = [cos(theta(:)) * radius, sin(theta(:)) * radius, zeros(num_points, 1)];
 % Rotate disk to slice plane
 z_axis = [0 0 1];
 normal = normal / norm(normal);
 v = cross(z_axis, normal);
 s = norm(v);
 if s == 0
 R = eye(3);
 else
 c = dot(z_axis, normal);
 vx = [ 0 -v(3) v(2);
 v(3) 0 -v(1);
 -v(2) v(1) 0 ];
 R = eye(3) + vx + vx^2 * ((1 - c) / (s^2));
 end
 rotated_pts = (R * circle_2d')' + center;
 
 % Triangulate and write STL
 vertices = [center; rotated_pts];
 faces = [(2:num_points+1)', [3:num_points+1 2]', ones(num_points, 1)];
 
 TR = triangulation(faces, vertices); % ✅ wrap in triangulation object
 fprintf('💾 Writing CSA disk STL to:\n %s\n', output_path);
 stlwrite(output_path, TR); % ✅ write with new format
end
