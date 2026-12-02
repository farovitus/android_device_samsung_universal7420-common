/*
 * Copyright (C) 2026 The LineageOS Project
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#include "HeartRate.h"

#include <algorithm>
#include <cmath>

namespace android {
namespace hardware {
namespace sensors {
namespace V2_1 {
namespace implementation {
namespace nk {

namespace {

constexpr double kWindowS = 6.0;
constexpr double kMinBpm = 35, kMaxBpm = 220;
constexpr double kPeakShare = 0.85;
constexpr double kLowCorr = 0.6, kMediumCorr = 0.8;
constexpr size_t kHistory = 5;

}  // namespace

double HeartRateEstimator::Biquad::run(double x) {
    /* transposed direct form II */
    const double y = b0 * x + z1;

    z1 = b1 * x - a1 * y + z2;
    z2 = b2 * x - a2 * y;
    return y;
}

/* RBJ cookbook low/high pass, Q = 1/sqrt(2) (Butterworth) */
HeartRateEstimator::Biquad HeartRateEstimator::makeBiquad(bool highPass, double f0, double fs) {
    const double w = 2 * M_PI * f0 / fs;
    const double c = std::cos(w);
    const double alpha = std::sin(w) * M_SQRT1_2;
    const double a0 = 1 + alpha;
    Biquad q;

    if (highPass) {
        q.b0 = (1 + c) / 2 / a0;
        q.b1 = -(1 + c) / a0;
    } else {
        q.b0 = (1 - c) / 2 / a0;
        q.b1 = (1 - c) / a0;
    }
    q.b2 = q.b0;
    q.a1 = -2 * c / a0;
    q.a2 = (1 - alpha) / a0;
    return q;
}

HeartRateEstimator::HeartRateEstimator(double rateHz, double contactCounts,
                                       double saturatedCounts)
    : mRate(rateHz),
      mContact(contactCounts),
      mSaturated(saturatedCounts),
      mWindow(static_cast<size_t>(kWindowS * rateHz)),
      mMinLag(static_cast<size_t>(std::floor(60 * rateHz / kMaxBpm))),
      mMaxLag(static_cast<size_t>(std::ceil(60 * rateHz / kMinBpm))),
      mHighPass(makeBiquad(true, 0.5, rateHz)),
      mLowPass(makeBiquad(false, 4.0, rateHz)),
      mRing(mWindow),
      mLinear(mWindow),
      mCorr(mMaxLag + 2) {
    reset();
}

void HeartRateEstimator::reset() {
    mStarted = false;
    mContactNow = false;
    mReported = false;
    mHistory.clear();
    mRingFill = mRingPos = 0;
}

void HeartRateEstimator::startContact(double ir) {
    mHighPass.clear();
    mLowPass.clear();
    mDc = ir;
    /* let the filters settle for a second before keeping samples */
    mSettle = static_cast<size_t>(mRate);
    mSinceEstimate = 0;
    mRingFill = mRingPos = 0;
    mHistory.clear();
}

bool HeartRateEstimator::report(float bpm, int8_t status, float* outBpm, int8_t* outStatus) {
    if (mReported && status == mLastStatus && std::fabs(bpm - mLastBpm) < 1.0f) return false;

    mReported = true;
    mLastBpm = *outBpm = bpm;
    mLastStatus = *outStatus = status;
    return true;
}

bool HeartRateEstimator::add(double ir, float* bpm, int8_t* status) {
    if (!mStarted) {
        mStarted = true;
        mDc = ir;
    }
    mDc += (ir - mDc) / (0.5 * mRate);

    const bool contact = mDc >= mContact && mDc < mSaturated;

    if (!contact) {
        mContactNow = false;
        return report(0.0f, kNoContact, bpm, status);
    }
    if (!mContactNow) {
        mContactNow = true;
        startContact(ir);
        return report(0.0f, kUnreliable, bpm, status);
    }

    const double x = mLowPass.run(mHighPass.run(ir - mDc));

    if (mSettle) {
        mSettle--;
        return false;
    }

    mRing[mRingPos] = x;
    mRingPos = (mRingPos + 1) % mWindow;
    mRingFill = std::min(mRingFill + 1, mWindow);

    if (++mSinceEstimate < static_cast<size_t>(mRate) || mRingFill < mWindow) return false;
    mSinceEstimate = 0;

    double rate, corr;
    if (!estimate(&rate, &corr)) return report(mLastBpm, kUnreliable, bpm, status);

    const int8_t s = corr >= kMediumCorr ? kMedium : corr >= kLowCorr ? kLow : kUnreliable;
    if (s == kUnreliable) return report(static_cast<float>(rate), s, bpm, status);

    mHistory.push_back(static_cast<float>(rate));
    if (mHistory.size() > kHistory) mHistory.erase(mHistory.begin());

    std::vector<float> sorted(mHistory);
    std::sort(sorted.begin(), sorted.end());
    return report(sorted[sorted.size() / 2], s, bpm, status);
}

bool HeartRateEstimator::estimate(double* bpm, double* corr) {
    const size_t n = mWindow;

    /* oldest first */
    for (size_t i = 0; i < n; i++) mLinear[i] = mRing[(mRingPos + i) % n];

    for (size_t k = mMinLag - 1; k <= mMaxLag + 1; k++) {
        double xy = 0, xx = 0, yy = 0;

        for (size_t i = 0; i + k < n; i++) {
            xy += mLinear[i] * mLinear[i + k];
            xx += mLinear[i] * mLinear[i];
            yy += mLinear[i + k] * mLinear[i + k];
        }
        mCorr[k] = xx > 0 && yy > 0 ? xy / std::sqrt(xx * yy) : 0;
    }

    auto isPeak = [&](size_t k) { return mCorr[k] > mCorr[k - 1] && mCorr[k] >= mCorr[k + 1]; };

    size_t best = 0;
    for (size_t k = mMinLag; k <= mMaxLag; k++)
        if (isPeak(k) && (!best || mCorr[k] > mCorr[best])) best = k;
    if (!best || mCorr[best] <= 0) return false;

    for (size_t k = mMinLag; k < best; k++) {
        if (isPeak(k) && mCorr[k] >= kPeakShare * mCorr[best]) {
            best = k;
            break;
        }
    }

    double lag = best;
    const double den = mCorr[best - 1] - 2 * mCorr[best] + mCorr[best + 1];
    if (den < 0) lag += 0.5 * (mCorr[best - 1] - mCorr[best + 1]) / den;

    *bpm = 60 * mRate / lag;
    *corr = mCorr[best];
    return true;
}

}  // namespace nk
}  // namespace implementation
}  // namespace V2_1
}  // namespace sensors
}  // namespace hardware
}  // namespace android
