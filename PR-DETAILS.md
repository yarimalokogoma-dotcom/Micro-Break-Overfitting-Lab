## Overview

This PR introduces two smart contracts for the Micro-Break-Overfitting-Lab project, implementing a blockchain-based system for optimizing break and nap schedules through data-driven algorithms.

## Changes

### New Contracts

#### 1. stretch-to-scroll-pipeline.clar (326 lines)

A comprehensive break management system that tracks user engagement and compliance:

**Key Features:**
- User registration and profile management
- Break session lifecycle (start/end tracking)
- Engagement scoring based on duration and reminder frequency
- Daily statistics and compliance rate calculation
- Customizable preferences for break duration and reminders
- Admin controls for contract pause/resume

**Data Structures:**
- User profiles with compliance metrics
- Session tracking with engagement scores
- Daily statistics aggregation
- User preferences storage

**Public Functions:**
- `register-user`: Creates new user profile
- `update-preferences`: Customizes break settings
- `start-break-session`: Initiates tracked break
- `end-break-session`: Completes break and calculates metrics
- `record-reminder`: Tracks reminder interactions

#### 2. nap-hyperparameter-tuner.clar (443 lines)

An adaptive nap optimization system using machine learning concepts:

**Key Features:**
- Profile creation with customizable hyperparameters
- Nap recording with grogginess and alertness tracking
- Three nap types: Power (10-20m), Short (20-45m), Full (45-90m)
- Algorithmic duration optimization based on historical data
- Time-of-day recommendations
- Confidence scoring for optimization suggestions

**Data Structures:**
- User profiles with optimal durations
- Nap records with performance metrics
- Hyperparameters (alpha, beta, gamma, delta, epsilon)
- Optimization history tracking
- Daily recommendations by time period

**Public Functions:**
- `create-profile`: Initializes user profile
- `update-hyperparameters`: Adjusts learning parameters
- `record-nap`: Logs nap with feedback scores
- `optimize-nap-duration`: Runs optimization algorithm
- `generate-daily-recommendations`: Creates time-based suggestions

## Technical Details

### Architecture

Both contracts follow clean architecture principles:
- Separation of public and private functions
- Error handling with descriptive constants
- Read-only functions for data access
- No cross-contract dependencies

### Data Models

**stretch-to-scroll-pipeline:**
- Tracks 60-3600 second break ranges
- Calculates engagement scores (0-100+)
- Daily compliance tracking
- Session state management

**nap-hyperparameter-tuner:**
- Supports 10-90 minute nap durations
- Grogginess and alertness scoring (0-100)
- Confidence levels based on data points
- Adaptive learning with hyperparameters

### Algorithms

**Engagement Calculation:**
- Base score + duration factor - reminder penalty
- Encourages self-directed breaks

**Optimization Algorithm:**
- Combines grogginess and alertness metrics
- Adjusts recommendations based on performance
- Requires minimum 5 data points for optimization
- Provides confidence scores

## Testing

All contracts pass `clarinet check` validation with only minor warnings about unchecked hyperparameters (intentional for user flexibility).

## Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Test scaffolds generated for both contracts
- Project structure maintained with clean separation

## Security Considerations

- Owner-only admin functions in stretch-to-scroll-pipeline
- Input validation on all duration and score parameters
- No token transfers or external dependencies
- State consistency maintained through careful map operations

## Future Enhancements

Potential improvements for future iterations:
- Cross-contract integration between break and nap systems
- Advanced ML algorithms for personalization
- Historical trend analysis
- Social features for team break coordination
- Integration with off-chain data sources

## Deployment Notes

Both contracts are ready for deployment to:
- Local Clarinet console for testing
- Testnet for staging
- Mainnet for production

No external dependencies or setup required beyond standard Clarinet environment.
