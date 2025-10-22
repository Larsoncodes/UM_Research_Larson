function is_simple = p_is_simple_gpu(N)
%P_IS_SIMPLE_GPU Check if a voxel is simple based on its 26 neighbors.
%   GPU-compatible version of p_is_simple. Requires p_oct_label to support GPU inputs.

n_p = size(N, 1);
is_simple = true(n_p, 1, 'like', N);

cube = zeros(n_p, 26, 'uint8');
cube(:, 1:13) = N(:, 1:13);
cube(:, 14:26) = N(:, 15:27);

label = 2 * ones(n_p, 1, 'uint8');

% For each neighbor index
for i = 1:26
    idx = cube(:, i) == 1 & is_simple;

    if any(idx)
        switch i
            case {1,2,4,5,10,11,13}
                cube(idx,:) = p_oct_label_gpu(1, label, cube(idx,:));
            case {3,6,12,14}
                cube(idx,:) = p_oct_label_gpu(2, label, cube(idx,:));
            case {7,8,15,16}
                cube(idx,:) = p_oct_label_gpu(3, label, cube(idx,:));
            case {9,17}
                cube(idx,:) = p_oct_label_gpu(4, label, cube(idx,:));
            case {18,19,21,22}
                cube(idx,:) = p_oct_label_gpu(5, label, cube(idx,:));
            case {20,23}
                cube(idx,:) = p_oct_label_gpu(6, label, cube(idx,:));
            case {24,25}
                cube(idx,:) = p_oct_label_gpu(7, label, cube(idx,:));
            case 26
                cube(idx,:) = p_oct_label_gpu(8, label, cube(idx,:));
        end

        label(idx) = label(idx) + 1;
        del_idx = label >= 4;
        if any(del_idx)
            is_simple(del_idx) = false;
        end
    end
end
end
