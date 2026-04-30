/**
 * Image Compression & Feature Extraction — Frontend Logic
 */

document.addEventListener('DOMContentLoaded', () => {
    const uploadArea = document.getElementById('upload-area');
    const fileInput = document.getElementById('file-input');
    const previewStrip = document.getElementById('preview-strip');
    const previewImg = document.getElementById('preview-img');
    const previewName = document.getElementById('preview-name');
    const previewSize = document.getElementById('preview-size');
    const btnRemove = document.getElementById('btn-remove');
    const btnProcess = document.getElementById('btn-process');
    const qualitySlider = document.getElementById('quality-slider');
    const qualityValue = document.getElementById('quality-value');
    const loadingOverlay = document.getElementById('loading-overlay');
    const loadingText = document.getElementById('loading-text');
    const resultsSection = document.getElementById('results-section');

    let selectedFile = null;

    // ==================== Upload Handling ====================

    uploadArea.addEventListener('click', () => fileInput.click());

    uploadArea.addEventListener('dragover', (e) => {
        e.preventDefault();
        uploadArea.classList.add('drag-over');
    });

    uploadArea.addEventListener('dragleave', () => {
        uploadArea.classList.remove('drag-over');
    });

    uploadArea.addEventListener('drop', (e) => {
        e.preventDefault();
        uploadArea.classList.remove('drag-over');
        const files = e.dataTransfer.files;
        if (files.length > 0) handleFile(files[0]);
    });

    fileInput.addEventListener('change', (e) => {
        if (e.target.files.length > 0) handleFile(e.target.files[0]);
    });

    function handleFile(file) {
        if (!file.type.startsWith('image/')) {
            alert('Please select a valid image file.');
            return;
        }
        selectedFile = file;
        const reader = new FileReader();
        reader.onload = (e) => {
            previewImg.src = e.target.result;
        };
        reader.readAsDataURL(file);

        previewName.textContent = file.name;
        previewSize.textContent = formatBytes(file.size);
        uploadArea.style.display = 'none';
        previewStrip.style.display = 'flex';
        btnProcess.disabled = false;
    }

    btnRemove.addEventListener('click', () => {
        selectedFile = null;
        fileInput.value = '';
        uploadArea.style.display = 'block';
        previewStrip.style.display = 'none';
        btnProcess.disabled = true;
    });

    // ==================== Quality Slider ====================

    qualitySlider.addEventListener('input', (e) => {
        qualityValue.textContent = e.target.value + '%';
    });

    // ==================== Process Image ====================

    btnProcess.addEventListener('click', async () => {
        if (!selectedFile) return;

        const quality = qualitySlider.value;
        const formData = new FormData();
        formData.append('image', selectedFile);
        formData.append('quality', quality);

        // Show loading
        loadingOverlay.style.display = 'flex';
        resultsSection.style.display = 'none';

        const loadingSteps = [
            'Compressing on sender side...',
            'Simulating data transmission...',
            'Decompressing on receiver side...',
            'Extracting image features...',
            'Computing PSNR & SSIM metrics...',
            'Generating comparison views...'
        ];

        let stepIndex = 0;
        const stepInterval = setInterval(() => {
            stepIndex = (stepIndex + 1) % loadingSteps.length;
            loadingText.textContent = loadingSteps[stepIndex];
        }, 800);

        try {
            const response = await fetch('/process', {
                method: 'POST',
                body: formData,
            });
            const data = await response.json();

            clearInterval(stepInterval);
            loadingOverlay.style.display = 'none';

            if (data.error) {
                alert('Error: ' + data.error);
                return;
            }

            displayResults(data);

        } catch (err) {
            clearInterval(stepInterval);
            loadingOverlay.style.display = 'none';
            alert('Processing failed: ' + err.message);
        }
    });

    // ==================== Display Results ====================

    function displayResults(data) {
        resultsSection.style.display = 'block';

        // Smooth scroll to results
        setTimeout(() => {
            resultsSection.scrollIntoView({ behavior: 'smooth', block: 'start' });
        }, 100);

        // --- Images ---
        document.getElementById('img-original').src = 'data:image/png;base64,' + data.images.original;
        document.getElementById('img-decompressed').src = 'data:image/png;base64,' + data.images.decompressed;
        document.getElementById('img-difference').src = 'data:image/png;base64,' + data.images.difference;

        // --- PSNR Metric ---
        const psnr = data.metrics.psnr;
        const psnrDisplay = psnr === Infinity ? '∞' : psnr.toFixed(2);
        document.getElementById('psnr-value').textContent = psnrDisplay;

        const psnrPercent = psnr === Infinity ? 100 : Math.min(psnr / 50 * 100, 100);
        const psnrOffset = 326.73 - (326.73 * psnrPercent / 100);
        setTimeout(() => {
            document.getElementById('psnr-circle').style.strokeDashoffset = psnrOffset;
        }, 300);

        const psnrQual = document.getElementById('psnr-quality');
        if (psnr >= 40) {
            psnrQual.textContent = '✅ Excellent Quality';
            psnrQual.style.background = 'rgba(16, 185, 129, 0.15)';
            psnrQual.style.color = '#10b981';
        } else if (psnr >= 30) {
            psnrQual.textContent = '🟢 Good Quality';
            psnrQual.style.background = 'rgba(6, 182, 212, 0.15)';
            psnrQual.style.color = '#06b6d4';
        } else if (psnr >= 20) {
            psnrQual.textContent = '🟡 Acceptable';
            psnrQual.style.background = 'rgba(245, 158, 11, 0.15)';
            psnrQual.style.color = '#f59e0b';
        } else {
            psnrQual.textContent = '🔴 Poor Quality';
            psnrQual.style.background = 'rgba(239, 68, 68, 0.15)';
            psnrQual.style.color = '#ef4444';
        }

        // --- SSIM Metric ---
        const ssimVal = data.metrics.ssim;
        document.getElementById('ssim-value').textContent = ssimVal.toFixed(4);

        const ssimPercent = ssimVal * 100;
        const ssimOffset = 326.73 - (326.73 * ssimPercent / 100);
        setTimeout(() => {
            document.getElementById('ssim-circle').style.strokeDashoffset = ssimOffset;
        }, 300);

        const ssimQual = document.getElementById('ssim-quality');
        if (ssimVal >= 0.95) {
            ssimQual.textContent = '✅ Near Perfect';
            ssimQual.style.background = 'rgba(16, 185, 129, 0.15)';
            ssimQual.style.color = '#10b981';
        } else if (ssimVal >= 0.85) {
            ssimQual.textContent = '🟢 High Similarity';
            ssimQual.style.background = 'rgba(6, 182, 212, 0.15)';
            ssimQual.style.color = '#06b6d4';
        } else if (ssimVal >= 0.7) {
            ssimQual.textContent = '🟡 Moderate';
            ssimQual.style.background = 'rgba(245, 158, 11, 0.15)';
            ssimQual.style.color = '#f59e0b';
        } else {
            ssimQual.textContent = '🔴 Low Similarity';
            ssimQual.style.background = 'rgba(239, 68, 68, 0.15)';
            ssimQual.style.color = '#ef4444';
        }

        // --- Compression Stats ---
        document.getElementById('original-size').textContent = formatBytes(data.metrics.original_size);
        document.getElementById('compressed-size').textContent = formatBytes(data.metrics.compressed_size);
        document.getElementById('compression-ratio').textContent = data.metrics.compression_ratio + ':1';
        document.getElementById('space-saved').textContent = data.metrics.space_saved + '%';

        const barPercent = data.metrics.space_saved;
        setTimeout(() => {
            document.getElementById('compression-bar').style.width = barPercent + '%';
        }, 300);

        // --- Feature Images ---
        document.getElementById('feat-edge-orig').src = 'data:image/png;base64,' + data.features.original.edge_image;
        document.getElementById('feat-edge-decomp').src = 'data:image/png;base64,' + data.features.decompressed.edge_image;
        document.getElementById('feat-lbp-orig').src = 'data:image/png;base64,' + data.features.original.lbp_image;
        document.getElementById('feat-lbp-decomp').src = 'data:image/png;base64,' + data.features.decompressed.lbp_image;
        document.getElementById('feat-contour-orig').src = 'data:image/png;base64,' + data.features.original.contour_image;
        document.getElementById('feat-contour-decomp').src = 'data:image/png;base64,' + data.features.decompressed.contour_image;

        // --- Statistical Feature Table ---
        const origF = data.features.original;
        const decF = data.features.decompressed;

        const stats = [
            ['Image Dimensions', `${origF.width} × ${origF.height}`, `${decF.width} × ${decF.height}`, '—'],
            ['Channels', origF.channels, decF.channels, '—'],
            ['Mean Intensity', origF.mean_intensity, decF.mean_intensity, (decF.mean_intensity - origF.mean_intensity).toFixed(4)],
            ['Std Deviation', origF.std_intensity, decF.std_intensity, (decF.std_intensity - origF.std_intensity).toFixed(4)],
            ['Min Intensity', origF.min_intensity, decF.min_intensity, decF.min_intensity - origF.min_intensity],
            ['Max Intensity', origF.max_intensity, decF.max_intensity, decF.max_intensity - origF.max_intensity],
            ['Median Intensity', origF.median_intensity, decF.median_intensity, (decF.median_intensity - origF.median_intensity).toFixed(4)],
            ['Edge Density', origF.edge_density, decF.edge_density, (decF.edge_density - origF.edge_density).toFixed(6)],
            ['Edge Pixels', origF.edge_pixels.toLocaleString(), decF.edge_pixels.toLocaleString(), (decF.edge_pixels - origF.edge_pixels).toLocaleString()],
            ['LBP Mean', origF.lbp_mean, decF.lbp_mean, (decF.lbp_mean - origF.lbp_mean).toFixed(4)],
            ['LBP Std Dev', origF.lbp_std, decF.lbp_std, (decF.lbp_std - origF.lbp_std).toFixed(4)],
            ['Contours Detected', origF.num_contours, decF.num_contours, decF.num_contours - origF.num_contours],
        ];

        if (origF.mean_color && decF.mean_color) {
            stats.push(
                ['Mean Red', origF.mean_color.Red, decF.mean_color.Red, (decF.mean_color.Red - origF.mean_color.Red).toFixed(2)],
                ['Mean Green', origF.mean_color.Green, decF.mean_color.Green, (decF.mean_color.Green - origF.mean_color.Green).toFixed(2)],
                ['Mean Blue', origF.mean_color.Blue, decF.mean_color.Blue, (decF.mean_color.Blue - origF.mean_color.Blue).toFixed(2)],
            );
        }

        const tbody = document.getElementById('stats-tbody');
        tbody.innerHTML = '';
        stats.forEach(row => {
            const tr = document.createElement('tr');
            row.forEach(cell => {
                const td = document.createElement('td');
                td.textContent = cell;
                tr.appendChild(td);
            });
            tbody.appendChild(tr);
        });

        // --- Histograms ---
        drawHistogram('hist-original', origF.color_histogram);
        drawHistogram('hist-decompressed', decF.color_histogram);
    }

    // ==================== Tabs ====================

    document.querySelectorAll('#comparison-tabs .tab').forEach(tab => {
        tab.addEventListener('click', () => {
            document.querySelectorAll('#comparison-tabs .tab').forEach(t => t.classList.remove('active'));
            tab.classList.add('active');

            const targetTab = tab.dataset.tab;
            document.getElementById('tab-side-by-side').style.display = targetTab === 'side-by-side' ? 'block' : 'none';
            document.getElementById('tab-difference').style.display = targetTab === 'difference' ? 'block' : 'none';
        });
    });

    // ==================== Histogram Drawing ====================

    function drawHistogram(canvasId, histData) {
        const canvas = document.getElementById(canvasId);
        const ctx = canvas.getContext('2d');

        // Set actual canvas resolution
        canvas.width = canvas.clientWidth * 2;
        canvas.height = canvas.clientHeight * 2;
        ctx.scale(2, 2);

        const w = canvas.clientWidth;
        const h = canvas.clientHeight;

        ctx.clearRect(0, 0, w, h);

        const colorMap = {
            'Red': 'rgba(239, 68, 68, 0.6)',
            'Green': 'rgba(16, 185, 129, 0.6)',
            'Blue': 'rgba(59, 130, 246, 0.6)',
            'Gray': 'rgba(148, 163, 184, 0.6)',
        };

        const channels = Object.keys(histData);
        const barWidth = w / 256;

        // Find global max for normalization
        let globalMax = 0;
        channels.forEach(ch => {
            const maxVal = Math.max(...histData[ch]);
            if (maxVal > globalMax) globalMax = maxVal;
        });

        channels.forEach(channel => {
            const data = histData[channel];
            const color = colorMap[channel] || 'rgba(148, 163, 184, 0.5)';

            ctx.fillStyle = color;
            ctx.beginPath();
            ctx.moveTo(0, h);

            for (let i = 0; i < data.length; i++) {
                const x = i * barWidth;
                const barH = (data[i] / globalMax) * (h - 10);
                ctx.lineTo(x, h - barH);
            }

            ctx.lineTo(w, h);
            ctx.closePath();
            ctx.fill();
        });

        // Axis label
        ctx.fillStyle = 'rgba(148, 163, 184, 0.5)';
        ctx.font = '10px Inter, sans-serif';
        ctx.fillText('0', 2, h - 2);
        ctx.fillText('255', w - 22, h - 2);
    }

    // ==================== Utilities ====================

    function formatBytes(bytes) {
        if (bytes === 0) return '0 B';
        const k = 1024;
        const sizes = ['B', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
    }
});
