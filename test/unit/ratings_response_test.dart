import 'package:flutter_test/flutter_test.dart';
import 'package:cooli_partner/models/api/auth_api_models.dart';

void main() {
  test('ratings response parses nested customer feedback and summary', () {
    final response = DriverRatingsResponse.fromJson({
      'data': {
        'driver_id': 42,
        'average_rating': '4.5',
        'total_ratings': 2,
        'rating_distribution': {'5_stars': 1, '4_stars': 1},
        'customer_reviews': [
          {
            'id': 100,
            'rating': 5,
            'customer': {
              'first_name': 'Alex',
              'last_name': 'Customer',
            },
            'comment': 'Great service',
            'booking': {
              'service_type': 'porter',
              'completed_at': '2026-12-20T10:00:00Z',
            },
          },
          {
            'id': 101,
            'score': 4,
            'customer_name': 'Sam',
            'feedback': 'On time',
            'date': '2026-12-19T10:00:00Z',
          },
        ],
      },
    });

    expect(response.driverId, 42);
    expect(response.overallRating, 4.5);
    expect(response.totalReviews, 2);
    expect(response.ratingBreakdown[5], 1);
    expect(response.ratingBreakdown[4], 1);
    expect(response.reviews, hasLength(2));
    expect(response.reviews.first['comment'], 'Great service');
  });

  test('ratings summary and distribution are derived from reviews if omitted',
      () {
    final response = DriverRatingsResponse.fromJson({
      'reviews': [
        {'rating': 5, 'comment': 'Excellent'},
        {'rating': 3, 'comment': 'Good'},
      ],
    });

    expect(response.overallRating, 4);
    expect(response.totalReviews, 2);
    expect(response.ratingBreakdown[5], 1);
    expect(response.ratingBreakdown[3], 1);
  });
}
