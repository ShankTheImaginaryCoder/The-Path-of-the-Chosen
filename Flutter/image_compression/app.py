"""
Image Compression & Decompression with Feature Extraction
==========================================================
Sender Side: Compress image using JPEG compression at variable quality levels.
Receiver Side: Decompress and reconstruct the image.
Analysis: Feature extraction, PSNR, and SSIM computation.
"""

import os
import io
import json
import base64
import uuid
import numpy as np
import cv2
from PIL import Image
from flask import Flask, render_template, request, jsonify
from skimage.metrics import structural_similarity as ssim
from skimage.feature import local_binary_pattern, canny
from werkzeug.utils import secure_filename

app = Flask(__name__)
app.config['UPLOAD_FOLDER'] = os.path.join(os.path.dirname(__file__), 'uploads')
app.config['MAX_CONTENT_LENGTH'] = 16 * 1024 * 1024  # 16MB max

os.makedirs(app.config['UPLOAD_FOLDER'], exist_ok=True)

ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'bmp', 'tiff', 'webp'}


def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


def compress_image(image_path, quality=50):
    """
    SENDER SIDE: Compress the image using JPEG compression.
    Returns compressed bytes and compressed file size.
    """
    img = cv2.imread(image_path)
    if img is None:
        raise ValueError("Could not read image file")

    # JPEG compression with specified quality
    encode_param = [int(cv2.IMWRITE_JPEG_QUALITY), quality]
    _, compressed_buffer = cv2.imencode('.jpg', img, encode_param)
    compressed_bytes = compressed_buffer.tobytes()

    return compressed_bytes, len(compressed_bytes)


def decompress_image(compressed_bytes):
    """
    RECEIVER SIDE: Decompress the image from compressed bytes.
    Reconstructs the image in original quality from the received data.
    """
    # Decode the compressed bytes back to an image
    np_arr = np.frombuffer(compressed_bytes, np.uint8)
    decompressed_img = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)

    return decompressed_img


def calculate_psnr(original, decompressed):
    """Calculate Peak Signal-to-Noise Ratio between original and decompressed images."""
    original = original.astype(np.float64)
    decompressed = decompressed.astype(np.float64)

    mse = np.mean((original - decompressed) ** 2)
    if mse == 0:
        return float('inf')  # Images are identical

    max_pixel = 255.0
    psnr_value = 10 * np.log10((max_pixel ** 2) / mse)
    return round(psnr_value, 4)


def calculate_ssim(original, decompressed):
    """Calculate Structural Similarity Index Measure between original and decompressed images."""
    # Convert to grayscale for SSIM calculation
    if len(original.shape) == 3:
        original_gray = cv2.cvtColor(original, cv2.COLOR_BGR2GRAY)
    else:
        original_gray = original

    if len(decompressed.shape) == 3:
        decompressed_gray = cv2.cvtColor(decompressed, cv2.COLOR_BGR2GRAY)
    else:
        decompressed_gray = decompressed

    # Ensure same dimensions
    if original_gray.shape != decompressed_gray.shape:
        decompressed_gray = cv2.resize(decompressed_gray, (original_gray.shape[1], original_gray.shape[0]))

    ssim_value = ssim(original_gray, decompressed_gray)
    return round(ssim_value, 6)


def extract_features(image):
    """
    Extract multiple features from the image:
    1. Edge Detection (Canny)
    2. Color Histogram
    3. Texture Features (LBP - Local Binary Pattern)
    4. Shape Features (Contours)
    5. Statistical Features (mean, std, etc.)
    """
    features = {}

    # Convert to grayscale
    if len(image.shape) == 3:
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    else:
        gray = image.copy()

    # --- 1. Edge Detection (Canny) ---
    edges = cv2.Canny(gray, 100, 200)
    edge_density = np.sum(edges > 0) / edges.size
    features['edge_density'] = round(float(edge_density), 6)
    features['edge_pixels'] = int(np.sum(edges > 0))
    features['total_pixels'] = int(edges.size)

    # Encode edge image for display
    _, edge_buffer = cv2.imencode('.png', edges)
    features['edge_image'] = base64.b64encode(edge_buffer).decode('utf-8')

    # --- 2. Color Histogram ---
    if len(image.shape) == 3:
        color_names = ['Blue', 'Green', 'Red']
        histograms = {}
        for i, color in enumerate(color_names):
            hist = cv2.calcHist([image], [i], None, [256], [0, 256])
            histograms[color] = hist.flatten().tolist()
        features['color_histogram'] = histograms
    else:
        hist = cv2.calcHist([gray], [0], None, [256], [0, 256])
        features['color_histogram'] = {'Gray': hist.flatten().tolist()}

    # --- 3. Texture Features (LBP) ---
    radius = 3
    n_points = 8 * radius
    lbp = local_binary_pattern(gray, n_points, radius, method='uniform')
    lbp_hist, _ = np.histogram(lbp.ravel(), bins=np.arange(0, n_points + 3), range=(0, n_points + 2))
    lbp_hist = lbp_hist.astype("float")
    lbp_hist /= (lbp_hist.sum() + 1e-7)
    features['lbp_histogram'] = lbp_hist.tolist()
    features['lbp_mean'] = round(float(np.mean(lbp)), 4)
    features['lbp_std'] = round(float(np.std(lbp)), 4)

    # Encode LBP image for display
    lbp_display = ((lbp / lbp.max()) * 255).astype(np.uint8)
    _, lbp_buffer = cv2.imencode('.png', lbp_display)
    features['lbp_image'] = base64.b64encode(lbp_buffer).decode('utf-8')

    # --- 4. Statistical Features ---
    features['mean_intensity'] = round(float(np.mean(gray)), 4)
    features['std_intensity'] = round(float(np.std(gray)), 4)
    features['min_intensity'] = int(np.min(gray))
    features['max_intensity'] = int(np.max(gray))
    features['median_intensity'] = float(np.median(gray))

    if len(image.shape) == 3:
        features['mean_color'] = {
            'Blue': round(float(np.mean(image[:, :, 0])), 2),
            'Green': round(float(np.mean(image[:, :, 1])), 2),
            'Red': round(float(np.mean(image[:, :, 2])), 2)
        }

    # --- 5. Contour / Shape Features ---
    _, thresh = cv2.threshold(gray, 127, 255, cv2.THRESH_BINARY)
    contours, _ = cv2.findContours(thresh, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    features['num_contours'] = len(contours)

    # Draw contours on image for display
    contour_img = image.copy() if len(image.shape) == 3 else cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)
    cv2.drawContours(contour_img, contours, -1, (0, 255, 0), 2)
    _, contour_buffer = cv2.imencode('.png', contour_img)
    features['contour_image'] = base64.b64encode(contour_buffer).decode('utf-8')

    # --- 6. Image Dimensions ---
    features['height'] = image.shape[0]
    features['width'] = image.shape[1]
    features['channels'] = image.shape[2] if len(image.shape) == 3 else 1

    return features


def image_to_base64(image):
    """Convert OpenCV image to base64 string for web display."""
    _, buffer = cv2.imencode('.png', image)
    return base64.b64encode(buffer).decode('utf-8')


@app.route('/')
def index():
    return render_template('index.html')


@app.route('/process', methods=['POST'])
def process_image():
    """Main processing endpoint: compress, decompress, extract features, compute metrics."""
    if 'image' not in request.files:
        return jsonify({'error': 'No image file uploaded'}), 400

    file = request.files['image']
    if file.filename == '':
        return jsonify({'error': 'No file selected'}), 400

    if not allowed_file(file.filename):
        return jsonify({'error': 'Invalid file type. Allowed: png, jpg, jpeg, bmp, tiff, webp'}), 400

    quality = int(request.form.get('quality', 50))

    # Save the uploaded file
    filename = secure_filename(file.filename)
    unique_name = f"{uuid.uuid4().hex}_{filename}"
    filepath = os.path.join(app.config['UPLOAD_FOLDER'], unique_name)
    file.save(filepath)

    try:
        # Read original image
        original_img = cv2.imread(filepath)
        if original_img is None:
            return jsonify({'error': 'Could not read the image'}), 400

        original_size = os.path.getsize(filepath)

        # ===== SENDER SIDE: Compress =====
        compressed_bytes, compressed_size = compress_image(filepath, quality)

        # ===== SIMULATE TRANSMISSION =====
        # Save compressed data to simulate sending
        compressed_path = filepath + '_compressed.jpg'
        with open(compressed_path, 'wb') as f:
            f.write(compressed_bytes)

        # ===== RECEIVER SIDE: Decompress =====
        decompressed_img = decompress_image(compressed_bytes)

        # Ensure same dimensions for comparison
        if original_img.shape != decompressed_img.shape:
            decompressed_img = cv2.resize(decompressed_img,
                                           (original_img.shape[1], original_img.shape[0]))

        # ===== QUALITY METRICS =====
        psnr_value = calculate_psnr(original_img, decompressed_img)
        ssim_value = calculate_ssim(original_img, decompressed_img)

        # ===== FEATURE EXTRACTION =====
        original_features = extract_features(original_img)
        decompressed_features = extract_features(decompressed_img)

        # Compression ratio
        compression_ratio = round(original_size / compressed_size, 2) if compressed_size > 0 else 0
        space_saved = round((1 - compressed_size / original_size) * 100, 2)

        # Convert images to base64 for web display
        original_b64 = image_to_base64(original_img)
        decompressed_b64 = image_to_base64(decompressed_img)

        # Create difference image (amplified for visibility)
        diff = cv2.absdiff(original_img, decompressed_img)
        diff_amplified = cv2.normalize(diff, None, 0, 255, cv2.NORM_MINMAX)
        diff_amplified = (diff_amplified * 3).clip(0, 255).astype(np.uint8)
        diff_b64 = image_to_base64(diff_amplified)

        response = {
            'success': True,
            'images': {
                'original': original_b64,
                'decompressed': decompressed_b64,
                'difference': diff_b64,
            },
            'metrics': {
                'psnr': psnr_value,
                'ssim': ssim_value,
                'original_size': original_size,
                'compressed_size': compressed_size,
                'compression_ratio': compression_ratio,
                'space_saved': space_saved,
                'quality': quality,
            },
            'features': {
                'original': {
                    'edge_image': original_features['edge_image'],
                    'lbp_image': original_features['lbp_image'],
                    'contour_image': original_features['contour_image'],
                    'edge_density': original_features['edge_density'],
                    'edge_pixels': original_features['edge_pixels'],
                    'total_pixels': original_features['total_pixels'],
                    'mean_intensity': original_features['mean_intensity'],
                    'std_intensity': original_features['std_intensity'],
                    'min_intensity': original_features['min_intensity'],
                    'max_intensity': original_features['max_intensity'],
                    'median_intensity': original_features['median_intensity'],
                    'lbp_mean': original_features['lbp_mean'],
                    'lbp_std': original_features['lbp_std'],
                    'num_contours': original_features['num_contours'],
                    'height': original_features['height'],
                    'width': original_features['width'],
                    'channels': original_features['channels'],
                    'color_histogram': original_features.get('color_histogram', {}),
                    'lbp_histogram': original_features.get('lbp_histogram', []),
                    'mean_color': original_features.get('mean_color', {}),
                },
                'decompressed': {
                    'edge_image': decompressed_features['edge_image'],
                    'lbp_image': decompressed_features['lbp_image'],
                    'contour_image': decompressed_features['contour_image'],
                    'edge_density': decompressed_features['edge_density'],
                    'edge_pixels': decompressed_features['edge_pixels'],
                    'total_pixels': decompressed_features['total_pixels'],
                    'mean_intensity': decompressed_features['mean_intensity'],
                    'std_intensity': decompressed_features['std_intensity'],
                    'min_intensity': decompressed_features['min_intensity'],
                    'max_intensity': decompressed_features['max_intensity'],
                    'median_intensity': decompressed_features['median_intensity'],
                    'lbp_mean': decompressed_features['lbp_mean'],
                    'lbp_std': decompressed_features['lbp_std'],
                    'num_contours': decompressed_features['num_contours'],
                    'height': decompressed_features['height'],
                    'width': decompressed_features['width'],
                    'channels': decompressed_features['channels'],
                    'color_histogram': decompressed_features.get('color_histogram', {}),
                    'lbp_histogram': decompressed_features.get('lbp_histogram', []),
                    'mean_color': decompressed_features.get('mean_color', {}),
                },
            }
        }

        return jsonify(response)

    except Exception as e:
        return jsonify({'error': str(e)}), 500

    finally:
        # Clean up uploaded files
        if os.path.exists(filepath):
            os.remove(filepath)
        compressed_path = filepath + '_compressed.jpg'
        if os.path.exists(compressed_path):
            os.remove(compressed_path)


if __name__ == '__main__':
    print("\n" + "=" * 60)
    print("  Image Compression & Feature Extraction Tool")
    print("  Open http://127.0.0.1:5000 in your browser")
    print("=" * 60 + "\n")
    app.run(debug=True, port=5000)
