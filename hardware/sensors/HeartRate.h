/*
 * Copyright (C) 2026 The LineageOS Project
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#pragma once

#include <cstddef>
#include <cstdint>
#include <vector>

namespace android {
namespace hardware {
namespace sensors {
namespace V2_1 {
namespace implementation {
namespace nk {

/*
 * Beats per minute from the IR photoplethysmogram of the MAX86900, for
 * TYPE_HEART_RATE. A finger on the window reflects the IR LED; the blood
 * volume pulse modulates it by about 0.1-2 %.
 *
 * Contact: the IR level (low-passed, 0.5 s) at or above a threshold in
 * ADC counts and below saturation. Signal: the IR level minus that
 * average, band-passed to 0.5-4 Hz (30-240 bpm) by two second-order
 * Butterworth sections. Rate: once a second, the normalised
 * autocorrelation of the last 6 s; the period is the shortest lag in
 * 35-220 bpm whose peak reaches 85 % of the highest one (a multiple of
 * the period can peak as high), refined by a parabola through the peak.
 * The peak height sets the status, and the median of the last five
 * accepted rates is reported.
 */
class HeartRateEstimator {
  public:
    /* the V1_0::SensorStatus values */
    enum Status : int8_t {
        kNoContact = -1,
        kUnreliable = 0,
        kLow = 1,
        kMedium = 2,
    };

    /*
     * contactCounts: the IR level from which a finger is on the window;
     * saturatedCounts: the level from which the photodiode is saturated.
     */
    HeartRateEstimator(double rateHz, double contactCounts, double saturatedCounts);

    void reset();

    /*
     * Feed one IR sample in ADC counts. Returns true when the reported
     * rate or status changed; then *bpm and *status hold the new values.
     */
    bool add(double ir, float* bpm, int8_t* status);

  private:
    struct Biquad {
        double b0 = 0, b1 = 0, b2 = 0, a1 = 0, a2 = 0;
        double z1 = 0, z2 = 0;

        double run(double x);
        void clear() { z1 = z2 = 0; }
    };

    static Biquad makeBiquad(bool highPass, double f0, double fs);
    void startContact(double ir);
    bool estimate(double* bpm, double* corr);
    bool report(float bpm, int8_t status, float* outBpm, int8_t* outStatus);

    const double mRate;
    const double mContact;
    const double mSaturated;
    const size_t mWindow;
    const size_t mMinLag;
    const size_t mMaxLag;

    Biquad mHighPass;
    Biquad mLowPass;
    double mDc = 0;
    bool mStarted = false;
    bool mContactNow = false;
    size_t mSettle = 0;
    size_t mSinceEstimate = 0;

    std::vector<double> mRing;
    size_t mRingPos = 0;
    size_t mRingFill = 0;
    std::vector<double> mLinear;
    std::vector<double> mCorr;
    std::vector<float> mHistory;

    bool mReported = false;
    float mLastBpm = 0;
    int8_t mLastStatus = kNoContact;
};

}  // namespace nk
}  // namespace implementation
}  // namespace V2_1
}  // namespace sensors
}  // namespace hardware
}  // namespace android
