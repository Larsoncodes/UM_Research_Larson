function cube = p_oct_label_gpu(octant, label, cube)
%P_OCT_LABEL_GPU GPU-compatible recursive octant labeling function

% Simplified version: only handles octant 1 using inline logic

if octant == 1
    idx = cube(:,1) == 1;
    if any(idx)
        cube(idx,1) = label(idx);
    end

    idx = cube(:,2) == 1;
    if any(idx)
        cube(idx,2) = label(idx);
        cube(idx,:) = p_oct_label_gpu(2, label(idx), cube(idx,:));
    end

    idx = cube(:,4) == 1;
    if any(idx)
        cube(idx,4) = label(idx);
        cube(idx,:) = p_oct_label_gpu(3, label(idx), cube(idx,:));
    end

    idx = cube(:,5) == 1;
    if any(idx)
        cube(idx,5) = label(idx);
        cube(idx,:) = p_oct_label_gpu(2, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(3, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(4, label(idx), cube(idx,:));
    end

    idx = cube(:,10) == 1;
    if any(idx)
        cube(idx,10) = label(idx);
        cube(idx,:) = p_oct_label_gpu(5, label(idx), cube(idx,:));
    end

    idx = cube(:,11) == 1;
    if any(idx)
        cube(idx,11) = label(idx);
        cube(idx,:) = p_oct_label_gpu(2, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(5, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(6, label(idx), cube(idx,:));
    end

    idx = cube(:,13) == 1;
    if any(idx)
        cube(idx,13) = label(idx);
        cube(idx,:) = p_oct_label_gpu(3, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(5, label(idx), cube(idx,:));
        cube(idx,:) = p_oct_label_gpu(7, label(idx), cube(idx,:));
    end
else
    cube = p_oct_label(octant, label, cube); % fallback to CPU for other octants
end
end
